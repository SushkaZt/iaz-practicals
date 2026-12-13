SELECT current_database(), current_user;
SELECT d.reg_no,d.title,p.name,t.name AS doc_type,d.status FROM training.documents d
JOIN training.departments p USING(department_id) JOIN training.document_types t USING(type_id) ORDER BY reg_no;
SELECT status,count(*) FROM training.documents GROUP BY status ORDER BY status;
SELECT count(*) AS links FROM training.document_tags;
SELECT conrelid::regclass,conname FROM pg_constraint WHERE connamespace='training'::regnamespace ORDER BY 1,2;
