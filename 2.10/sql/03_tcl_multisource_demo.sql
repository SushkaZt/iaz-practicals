-- У VS Code виділяйте по ОДНІЙ команді до крапки з комою.
-- Залишайтеся в одній вкладці й на одному підключенні iaz210.
-- 0. Оновлюємо дати лише трьох навчальних прикладів перед показом.
UPDATE oiaz.report
SET report_date = current_date - days_ago,
    report_dt = now() - days_ago * interval '1 day'
FROM (VALUES ('Приклад А',2),('Приклад Б',13),('Поза періодом',14)) AS d(label,days_ago)
WHERE report_type = 'TEST' AND summary = label;

-- 1. Функція. Очікуємо 4 + 3 = 7.
SELECT report_date,value FROM oiaz.report JOIN oiaz.report_item USING (report_id)
WHERE direction = 'Східний' AND metric = 'reserves'
  AND current_date - report_date BETWEEN 0 AND 13 ORDER BY report_date DESC;
SELECT oiaz.fn_strategic_reserve_index('Східний', 14);

-- 2. Початок. Запам’ятовуємо номери попередніх звітів для повторного показу.
BEGIN;
CREATE TEMP TABLE demo_start ON COMMIT PRESERVE ROWS AS
    SELECT max(report_id) AS last_id FROM oiaz.report;

-- 3. Правильне введення двох показників. Зберігаємо точку повернення.
CALL oiaz.sp_register_strategic_intel(1,'Південний','IMINT',
    ARRAY['reserves','movements'],ARRAY[2,1]);
SAVEPOINT sp_imint_ok;

-- 4. Навмисна помилка. Після неї одразу виконайте крок 5.
CALL oiaz.sp_register_strategic_intel(2,'Південний','SIGINT',
    ARRAY['movements'],ARRAY[-3]);

-- 5. Відновлюємо транзакцію. Перевірка має показати лише IMINT.
ROLLBACK TO SAVEPOINT sp_imint_ok;
SELECT report_type FROM oiaz.report
WHERE report_id > (SELECT last_id FROM demo_start);

-- 6. Виправлена кількість. Фіксуємо обидва зведення.
CALL oiaz.sp_register_strategic_intel(2,'Південний','SIGINT',
    ARRAY['movements'],ARRAY[3]);
COMMIT;

-- 7. Два звіти, три показники, жодного від’ємного числа.
SELECT report_id, report_type, metric, value
FROM oiaz.report JOIN oiaz.report_item USING (report_id)
WHERE report_id > (SELECT last_id FROM demo_start)
ORDER BY report_id, item_id;

-- 8. Прибираємо лише тимчасову позначку для повторного запуску.
DROP TABLE pg_temp.demo_start;
