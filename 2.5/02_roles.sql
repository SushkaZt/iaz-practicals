-- Виконати один раз в окремому навчальному кластері.
BEGIN;
CREATE ROLE lab25_reader NOLOGIN;
CREATE ROLE lab25_editor NOLOGIN;
CREATE ROLE lab25_analyst LOGIN INHERIT;
CREATE ROLE lab25_operator LOGIN INHERIT;
CREATE ROLE lab25_auditor LOGIN INHERIT;
GRANT lab25_reader TO lab25_editor,lab25_analyst;
GRANT lab25_editor TO lab25_operator;
COMMIT;
