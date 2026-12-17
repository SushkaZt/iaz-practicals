SELECT direction, oiaz.fn_strategic_reserve_index(direction,14) FROM (SELECT DISTINCT direction FROM oiaz.report) AS d;
CALL oiaz.sp_register_strategic_intel(999,'Східний','IMINT',ARRAY['reserves'],ARRAY[1]);
CALL oiaz.sp_register_strategic_intel(1,'  ','IMINT',ARRAY['reserves'],ARRAY[1]);
CALL oiaz.sp_register_strategic_intel(1,'Східний','IMINT',ARRAY['reserves'],ARRAY[1,2]);
SELECT count(*) FROM oiaz.report;
