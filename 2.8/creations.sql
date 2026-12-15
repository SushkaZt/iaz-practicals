BEGIN;

DROP SCHEMA IF EXISTS oiaz CASCADE;

CREATE SCHEMA oiaz;

SET search_path = oiaz, public;

CREATE TABLE unit (
    unit_id BIGSERIAL PRIMARY KEY,
    unit_code TEXT NOT NULL UNIQUE,
    unit_name TEXT NOT NULL
);

CREATE TABLE report (
    report_id BIGSERIAL PRIMARY KEY,
    report_date DATE NOT NULL,
    report_dt TIMESTAMPTZ NOT NULL,
    unit_id BIGINT NOT NULL REFERENCES unit (unit_id),
    direction TEXT NOT NULL CHECK (
        direction IN ('N', 'E', 'S', 'W', 'C')
    ),
    report_type TEXT NOT NULL CHECK (
        report_type IN ('SITREP', 'SPOTREP', 'LOGREP')
    ),
    severity SMALLINT NOT NULL CHECK (severity BETWEEN 1 AND 5),
    summary TEXT NOT NULL
);

CREATE TABLE report_item (
    item_id BIGSERIAL PRIMARY KEY,
    report_id BIGINT NOT NULL REFERENCES report (report_id) ON DELETE CASCADE,
    metric TEXT NOT NULL CHECK (
        metric IN (
            'engagements',
            'enemy_kia',
            'enemy_eq',
            'drone_mentions',
            'ew_mentions'
        )
    ),
    value INT NOT NULL CHECK (value >= 0)
);

CREATE INDEX report_date_idx ON report (report_date);

CREATE INDEX report_dt_idx ON report (report_dt);

CREATE INDEX report_unit_dt_idx ON report (unit_id, report_dt DESC);

CREATE INDEX report_item_report_idx ON report_item (report_id);

CREATE INDEX report_item_metric_idx ON report_item (metric);

INSERT INTO
    unit (unit_code, unit_name)
VALUES ('U-03BN', '3-й батальйон'),
    ('U-07BN', '7-й батальйон'),
    ('U-12BN', '12-й батальйон'),
    ('U-21CO', '21-ша рота'),
    ('U-05CO', '5-та рота');

WITH
    u AS (
        SELECT unit_id
        FROM unit
    ),
    r AS (
        INSERT INTO
            report (
                report_date,
                report_dt,
                unit_id,
                direction,
                report_type,
                severity,
                summary
            )
        SELECT (dt)::date,
            dt,
            (
                SELECT unit_id
                FROM u
                ORDER BY random()
                LIMIT 1
            ),
            (
                ARRAY['N', 'E', 'S', 'W', 'C']
            ) [1 + (random() * 4)::int],
            (
                ARRAY['SITREP', 'SPOTREP', 'LOGREP']
            ) [1 + (random() * 2)::int],
            1 + (random() * 4)::int,
            'Report #' || gs::text || ' | key points generated'
        FROM (
                SELECT gs, now() - (
                        random() * interval '3 months'
                    ) AS dt
                FROM generate_series(1, 20000) gs
            ) x
        RETURNING
            report_id,
            severity
    )
INSERT INTO
    report_item (report_id, metric, value)
SELECT
    r.report_id,
    m.metric,
    CASE m.metric
        WHEN 'engagements' THEN (
            r.severity * (1 + (random() * 5)::int)
        )
        WHEN 'enemy_kia' THEN (
            r.severity * (random() * 12)::int
        )
        WHEN 'enemy_eq' THEN (
            r.severity * (random() * 6)::int
        )
        WHEN 'drone_mentions' THEN ((random() * 10)::int)
        WHEN 'ew_mentions' THEN ((random() * 8)::int)
    END
FROM r
    CROSS JOIN (
        VALUES ('engagements'), ('enemy_kia'), ('enemy_eq'), ('drone_mentions'), ('ew_mentions')
    ) AS m (metric);

COMMIT;


SET search_path = oiaz, public;

SELECT * 
FROM unit;
SELECT 
    report_id   AS "Номер донесення",
    report_date AS "Дата",
    direction   AS "Напрямок",
    report_type AS "Тип",
    severity    AS "Критичність"
FROM report
LIMIT 15;
SELECT 
    report_id,
    report_dt,
    unit_id,
    direction,
    severity,
    summary
FROM report
WHERE report_type = 'SPOTREP'
  AND severity >= 4
  AND direction IN ('E', 'S')
LIMIT 20;

SELECT 
    report_id,
    report_dt,
    direction,
    report_type,
    severity
FROM report
WHERE report_dt >= now() - INTERVAL '7 days'
  AND severity BETWEEN 3 AND 5
ORDER BY report_dt DESC
LIMIT 25;
SELECT report_id, report_date, summary
FROM report
WHERE summary ILIKE '%#105%'
LIMIT 10;
SELECT DISTINCT metric
FROM report_item;

SELECT 
    report_dt,
    unit_id,
    direction,
    severity,
    summary
FROM report
WHERE report_type = 'SITREP'
ORDER BY severity DESC, report_dt DESC
LIMIT 10;

SELECT report_id, report_dt, unit_id, direction, report_type, severity, summary
FROM report
WHERE report_type = 'LOGREP'
  AND direction = 'N'
ORDER BY report_dt DESC
LIMIT 15;

SELECT item_id, report_id, metric, value
FROM report_item
WHERE metric = 'drone_mentions'
  AND value >= 8
ORDER BY value DESC, item_id ASC
LIMIT 20;

SELECT report_id, report_date, report_dt, unit_id, direction, report_type, summary
FROM report
WHERE report_date = CURRENT_DATE - 1
  AND severity = 5
ORDER BY report_dt DESC;


SELECT 
    r.report_id,
    r.report_dt,
    u.unit_code,
    u.unit_name,
    r.direction,
    r.report_type,
    r.severity
FROM report r
INNER JOIN unit u ON r.unit_id = u.unit_id
WHERE r.severity = 5
		ORDER BY r.report_dt DESC
		LIMIT 15;

SELECT 
    u.unit_code,
    u.unit_name,
    COUNT(r.report_id)            AS total_reports,
    ROUND(AVG(r.severity), 2)     AS avg_severity,
    MAX(r.report_dt)              AS last_report_time
FROM unit u
LEFT JOIN report r 
    ON u.unit_id = r.unit_id 
   AND r.report_dt >= now() - INTERVAL '30 days'
GROUP BY u.unit_code, u.unit_name
HAVING COUNT(r.report_id) > 100
ORDER BY total_reports DESC;

SELECT 
    r.direction        AS "Напрямок",
    u.unit_name        AS "Підрозділ",
    ri.metric          AS "Показник",
    SUM(ri.value)      AS "Сумарне значення",
    MAX(ri.value)      AS "Максимум за одне донесення"
FROM report r
JOIN unit u ON r.unit_id = u.unit_id
JOIN report_item ri ON r.report_id = ri.report_id
WHERE ri.metric IN ('enemy_kia', 'enemy_eq')
  AND r.report_date >= date_trunc('month', CURRENT_DATE)
GROUP BY r.direction, u.unit_name, ri.metric
ORDER BY r.direction, u.unit_name, ri.metric;

WITH recent_metrics AS (
    SELECT 
        r.unit_id,
        ri.metric,
        ri.value
    FROM report r
    JOIN report_item ri ON r.report_id = ri.report_id
    WHERE r.report_dt >= now() - INTERVAL '14 days'
)
SELECT 
    u.unit_code AS "Код",
    u.unit_name AS "Підрозділ",
    COALESCE(SUM(rm.value) FILTER (WHERE rm.metric = 'engagements'), 0)    AS "Бойові зіткнення",
    COALESCE(SUM(rm.value) FILTER (WHERE rm.metric = 'enemy_kia'), 0)      AS "Втрати о/с пр-ка",
    COALESCE(SUM(rm.value) FILTER (WHERE rm.metric = 'enemy_eq'), 0)       AS "Знищено техніки",
    COALESCE(SUM(rm.value) FILTER (WHERE rm.metric = 'drone_mentions'), 0) AS "Застосування БпЛА",
    COALESCE(SUM(rm.value) FILTER (WHERE rm.metric = 'ew_mentions'), 0)    AS "Активність РЕБ"
FROM unit u
LEFT JOIN recent_metrics rm ON u.unit_id = rm.unit_id
GROUP BY u.unit_code, u.unit_name
ORDER BY "Бойові зіткнення" DESC;


SELECT 
    u.unit_code                     AS "Код підрозділу",
    u.unit_name                     AS "Підрозділ",
    COUNT(DISTINCT r.report_id)     AS "Кількість SPOTREP",
    SUM(ri.value)                   AS "Сумарна активність РЕБ"
FROM unit u
JOIN report r ON u.unit_id = r.unit_id
JOIN report_item ri ON r.report_id = ri.report_id
WHERE r.report_type = 'SPOTREP'
  AND ri.metric = 'ew_mentions'
GROUP BY u.unit_code, u.unit_name
ORDER BY "Сумарна активність РЕБ" DESC
LIMIT 3; 


SELECT 
    direction                                       AS "Напрямок",
    COUNT(*)                                        AS "Усього донесень",
    COUNT(*) FILTER (WHERE severity >= 4)           AS "Критичних (4–5)",
    ROUND(
        100.0 * COUNT(*) FILTER (WHERE severity >= 4) / COUNT(*),
        1
    )                                               AS "Частка критичних, %"
FROM report
GROUP BY direction
HAVING COUNT(*) FILTER (WHERE severity >= 4) > 500
ORDER BY "Критичних (4–5)" DESC;

SELECT 
    r.report_date           AS "Дата",
    COUNT(r.report_id)      AS "Кількість донесень",
    SUM(ri.value)           AS "Зафіксовано зіткнень"
FROM report r
JOIN unit u ON r.unit_id = u.unit_id
JOIN report_item ri ON r.report_id = ri.report_id
WHERE u.unit_code = 'U-03BN'
  AND ri.metric = 'engagements'
  AND r.report_date >= CURRENT_DATE - INTERVAL '10 days'
GROUP BY r.report_date
ORDER BY r.report_date ASC;

