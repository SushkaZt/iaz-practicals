-- Функція читає дані. Сьогодні входить до періоду.
CREATE OR REPLACE FUNCTION oiaz.fn_strategic_reserve_index(p_direction text, p_days int)
RETURNS text LANGUAGE plpgsql AS $$
DECLARE
    total bigint;
BEGIN
    IF p_days IS NULL OR p_days < 1 THEN
        RAISE EXCEPTION 'Кількість днів має бути додатною';
    END IF;
    IF p_direction IS NULL OR btrim(p_direction) NOT IN ('Східний','Південний','Північно-Східний') THEN
        RAISE EXCEPTION 'Невідомий напрямок';
    END IF;
    SELECT sum(i.value) INTO total
    FROM oiaz.report r JOIN oiaz.report_item i USING (report_id)
    WHERE r.direction = btrim(p_direction)
      AND current_date - r.report_date BETWEEN 0 AND p_days - 1
      AND i.metric = 'reserves';

    -- Умовні межі потрібні лише для тестування трьох гілок.
    IF total IS NULL THEN
        RAISE EXCEPTION 'За цей період немає даних';
    ELSIF total < 5 THEN
        RETURN 'Стабільна обстановка';
    ELSIF total < 10 THEN
        RETURN 'Ознаки накопичення резервів';
    ELSE
        RETURN 'Критична концентрація угруповання';
    END IF;
END;
$$;

-- Процедура записує одне зведення і набір пар «показник, значення».
CREATE OR REPLACE PROCEDURE oiaz.sp_register_strategic_intel(
    p_unit_id bigint, p_direction text, p_source text,
    p_metrics text[], p_values int[]
) LANGUAGE plpgsql AS $$
DECLARE
    new_id bigint;
BEGIN
    IF NOT EXISTS (SELECT 1 FROM oiaz.unit WHERE unit_id = p_unit_id) THEN
        RAISE EXCEPTION 'Підрозділ % не існує', p_unit_id;
    END IF;
    IF coalesce(btrim(p_direction),'') = '' THEN
        RAISE EXCEPTION 'Вкажіть напрямок';
    END IF;
    IF coalesce(cardinality(p_metrics),0) = 0
       OR cardinality(p_metrics) IS DISTINCT FROM cardinality(p_values) THEN
        RAISE EXCEPTION 'Кожному показнику має відповідати одне значення';
    END IF;
    IF EXISTS (SELECT 1 FROM unnest(p_values) AS n WHERE n < 0 OR n IS NULL) THEN
        RAISE EXCEPTION 'Значення не може бути від’ємним або порожнім';
    END IF;

    INSERT INTO oiaz.report (unit_id,direction,report_type,summary)
    VALUES (p_unit_id,btrim(p_direction),p_source,'Навчальний запис')
    RETURNING report_id INTO new_id;

    INSERT INTO oiaz.report_item (report_id,metric,value)
    SELECT new_id, metric, qty FROM unnest(p_metrics,p_values) AS pair(metric,qty);
END;
$$;
