BEGIN;
CREATE SCHEMA training;
SET LOCAL search_path=training;
CREATE TABLE departments(department_id serial PRIMARY KEY,name text UNIQUE NOT NULL);
CREATE TABLE document_types(type_id serial PRIMARY KEY,name text UNIQUE NOT NULL);
CREATE TABLE tags(tag_id serial PRIMARY KEY,name text UNIQUE NOT NULL);
CREATE TABLE documents(document_id serial PRIMARY KEY, reg_no text UNIQUE NOT NULL,
 title text NOT NULL, created_on date NOT NULL, department_id int NOT NULL REFERENCES departments,
 type_id int NOT NULL REFERENCES document_types,status text DEFAULT 'draft' NOT NULL
 CHECK(status IN ('draft','review','closed')));
CREATE TABLE document_tags(document_id int REFERENCES documents,tag_id int REFERENCES tags,PRIMARY KEY(document_id,tag_id));
INSERT INTO departments(name) VALUES ('Група 01'),('Група 02'),('Група 03'),('Група 04'),('Група 05'),('Група 06');
INSERT INTO document_types(name) VALUES ('Повідомлення'),('Акт'),('Звіт');
INSERT INTO tags(name) VALUES ('Фішинг'),('Аномальний вхід'),('Збій доступу'),('Втрата носія'),('Порушення політики'),('Пріоритет');
INSERT INTO documents(reg_no,title,created_on,department_id,type_id,status)
SELECT 'D-'||lpad(n::text,3,'0'),name||' • подія '||n,date '2026-12-01'+n,team,1,
CASE WHEN risk>70 THEN 'review' ELSE 'draft' END
FROM (VALUES (1,1,1,94),(2,2,3,70),(3,3,2,36),(4,1,6,82),(5,4,4,91),(6,5,5,28),(7,3,1,50),(8,2,2,71),(9,1,5,62),(10,5,3,42)) v(n,k,team,risk)
JOIN tags ON tag_id=k ORDER BY n;
INSERT INTO document_tags SELECT document_id,tag_id FROM documents JOIN tags ON title LIKE name||' •%';
INSERT INTO document_tags SELECT document_id,6 FROM documents WHERE status='review';
COMMIT;
