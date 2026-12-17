-- Виконайте один раз у порожній навчальній базі iaz210.
-- Зберігаємо структуру 2.8, адаптуємо напрямки, типи й показники.
BEGIN;
CREATE SCHEMA oiaz;

CREATE TABLE oiaz.unit (
    unit_id bigint PRIMARY KEY,
    unit_code text UNIQUE NOT NULL,
    unit_name text NOT NULL
);

CREATE TABLE oiaz.report (
    report_id bigserial PRIMARY KEY,
    report_date date NOT NULL DEFAULT current_date,
    report_dt timestamptz NOT NULL DEFAULT now(),
    unit_id bigint NOT NULL REFERENCES oiaz.unit,
    direction text NOT NULL CHECK (direction IN ('Східний','Південний','Північно-Східний')),
    report_type text NOT NULL CHECK (report_type IN ('TEST','IMINT','SIGINT')),
    severity smallint NOT NULL DEFAULT 1 CHECK (severity BETWEEN 1 AND 5),
    summary text NOT NULL
);

CREATE TABLE oiaz.report_item (
    item_id bigserial PRIMARY KEY,
    report_id bigint NOT NULL REFERENCES oiaz.report,
    metric text NOT NULL CHECK (metric IN ('reserves','movements')),
    value int NOT NULL CHECK (value >= 0),
    UNIQUE (report_id, metric)
);

INSERT INTO oiaz.unit VALUES (1,'A','Навчальна група А'), (2,'B','Навчальна група Б');

-- Вигадані незалежні записи. Номер дня 0 означає сьогодні.
INSERT INTO oiaz.report (report_date,report_dt,unit_id,direction,report_type,summary)
SELECT current_date - days_ago, now() - days_ago * interval '1 day', 1, dir, 'TEST', label
FROM (VALUES
    (2,  'Східний',          'Приклад А'),
    (13, 'Східний',          'Приклад Б'),
    (14, 'Східний',          'Поза періодом'),
    (1,  'Південний',        'Приклад В'),
    (1,  'Північно-Східний', 'Приклад Г')
) AS sample(days_ago,dir,label);

INSERT INTO oiaz.report_item (report_id,metric,value)
SELECT report_id,'reserves',qty
FROM oiaz.report JOIN (VALUES
    ('Приклад А',4), ('Приклад Б',3), ('Поза періодом',20),
    ('Приклад В',2), ('Приклад Г',12)
) AS sample(label,qty) ON summary = label;
COMMIT;

SELECT report_date,direction,summary,metric,value
FROM oiaz.report JOIN oiaz.report_item USING (report_id)
ORDER BY report_date DESC;
