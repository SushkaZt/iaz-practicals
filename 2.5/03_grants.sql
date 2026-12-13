BEGIN;
SELECT current_database() AS dbname \gset
REVOKE ALL ON DATABASE :"dbname" FROM PUBLIC;
GRANT CONNECT ON DATABASE :"dbname" TO lab25_reader,lab25_auditor;
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
REVOKE ALL ON SCHEMA training FROM PUBLIC;
GRANT USAGE ON SCHEMA training TO lab25_reader,lab25_auditor;
GRANT SELECT ON ALL TABLES IN SCHEMA training TO lab25_reader;
ALTER DEFAULT PRIVILEGES IN SCHEMA training GRANT SELECT ON TABLES TO lab25_reader;
GRANT INSERT, UPDATE ON training.documents TO lab25_editor;
GRANT USAGE ON SEQUENCE training.documents_document_id_seq TO lab25_editor;
GRANT SELECT ON training.documents,training.document_types TO lab25_auditor;
COMMIT;
