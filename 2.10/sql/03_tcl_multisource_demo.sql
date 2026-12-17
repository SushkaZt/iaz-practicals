-- Дати тестових записів відносно поточного дня
UPDATE oiaz.report
SET report_date = current_date - days_ago,
    report_dt = now() - days_ago * interval '1 day'
FROM (VALUES ('Приклад А',2),('Приклад Б',13),('Поза періодом',14)) AS d(label,days_ago)
WHERE report_type = 'TEST' AND summary = label;

-- Вибірка та підсумок за 14 днів
SELECT report_date,value FROM oiaz.report JOIN oiaz.report_item USING (report_id)
WHERE direction = 'Східний' AND metric = 'reserves'
  AND current_date - report_date BETWEEN 0 AND 13 ORDER BY report_date DESC;
SELECT oiaz.fn_strategic_reserve_index('Східний', 14);

-- Початковий стан транзакції
BEGIN;
CREATE TEMP TABLE demo_start ON COMMIT PRESERVE ROWS AS
    SELECT max(report_id) AS last_id FROM oiaz.report;

-- Запис IMINT і точка збереження
CALL oiaz.sp_register_strategic_intel(1,'Південний','IMINT',
    ARRAY['reserves','movements'],ARRAY[2,1]);
SAVEPOINT sp_imint_ok;

-- Негативний тест SIGINT
CALL oiaz.sp_register_strategic_intel(2,'Південний','SIGINT',
    ARRAY['movements'],ARRAY[-3]);

-- Частковий відкат і перевірка збереженого зведення
ROLLBACK TO SAVEPOINT sp_imint_ok;
SELECT report_type FROM oiaz.report
WHERE report_id > (SELECT last_id FROM demo_start);

-- Виправлення SIGINT і фіксація транзакції
CALL oiaz.sp_register_strategic_intel(2,'Південний','SIGINT',
    ARRAY['movements'],ARRAY[3]);
COMMIT;

-- Показники нових зведень
SELECT report_id, report_type, metric, value
FROM oiaz.report JOIN oiaz.report_item USING (report_id)
WHERE report_id > (SELECT last_id FROM demo_start)
ORDER BY report_id, item_id;

-- Завершення роботи з тимчасовою таблицею
DROP TABLE pg_temp.demo_start;
