BEGIN;
CREATE TABLE training.test_access(id int PRIMARY KEY);
INSERT INTO training.test_access VALUES(1);
SET LOCAL ROLE lab25_analyst;
SELECT current_user,count(*) FROM training.documents;
SELECT * FROM training.test_access;
DO $$ BEGIN
 BEGIN CREATE TABLE training.analyst_test(id int); RAISE EXCEPTION 'unexpected CREATE'; EXCEPTION WHEN insufficient_privilege THEN RAISE NOTICE 'PASS analyst CREATE denied'; END;
 BEGIN UPDATE training.documents SET status='review'; RAISE EXCEPTION 'unexpected UPDATE'; EXCEPTION WHEN insufficient_privilege THEN RAISE NOTICE 'PASS analyst UPDATE denied'; END;
END $$;
RESET ROLE;
SET LOCAL ROLE lab25_operator;
INSERT INTO training.documents(reg_no,title,created_on,department_id,type_id)
VALUES ('LAB-TEST','Тест',CURRENT_DATE,1,1) RETURNING document_id,status;
UPDATE training.documents SET status='review' WHERE reg_no='LAB-TEST' RETURNING status;
DO $$ BEGIN
 BEGIN DELETE FROM training.documents; RAISE EXCEPTION 'unexpected DELETE'; EXCEPTION WHEN insufficient_privilege THEN RAISE NOTICE 'PASS operator DELETE denied'; END;
 BEGIN UPDATE training.departments SET name='Test'; RAISE EXCEPTION 'unexpected UPDATE'; EXCEPTION WHEN insufficient_privilege THEN RAISE NOTICE 'PASS departments UPDATE denied'; END;
END $$;
RESET ROLE;
REVOKE UPDATE ON training.documents FROM lab25_editor;
SET LOCAL ROLE lab25_operator;
DO $$ BEGIN
 BEGIN UPDATE training.documents SET status='draft'; RAISE EXCEPTION 'unexpected UPDATE'; EXCEPTION WHEN insufficient_privilege THEN RAISE NOTICE 'PASS REVOKE'; END;
END $$;
RESET ROLE;
GRANT UPDATE ON training.documents TO lab25_editor;
SET LOCAL ROLE lab25_operator;
UPDATE training.documents SET status='review' WHERE reg_no='D-001';
RESET ROLE;
SET LOCAL ROLE lab25_auditor;
SELECT current_user,count(*) FROM training.documents JOIN training.document_types USING(type_id);
DO $$ BEGIN
 IF pg_has_role(current_user,'lab25_reader','MEMBER') OR NOT has_database_privilege(current_database(),'CONNECT') THEN RAISE EXCEPTION 'auditor role'; END IF;
 BEGIN PERFORM 1 FROM training.tags; RAISE EXCEPTION 'unexpected SELECT'; EXCEPTION WHEN insufficient_privilege THEN RAISE NOTICE 'PASS auditor tags denied'; END;
 BEGIN UPDATE training.documents SET status='draft'; RAISE EXCEPTION 'unexpected UPDATE'; EXCEPTION WHEN insufficient_privilege THEN RAISE NOTICE 'PASS auditor UPDATE denied'; END;
END $$;
ROLLBACK;
