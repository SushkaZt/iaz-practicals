-- 4 пріоритетні події
SELECT * FROM incidents WHERE risk>70 ORDER BY risk DESC;
-- Частота за типами
SELECT kind_id, COUNT(*) AS total FROM incidents GROUP BY kind_id ORDER BY total DESC,kind_id;
-- Відповідальність за кожну подію
SELECT i.id,k.name AS kind,u.name AS team,r.name AS region,i.risk
FROM incidents i JOIN kinds k ON i.kind_id=k.id JOIN units u ON i.unit_id=u.id
JOIN regions r ON u.region_id=r.id ORDER BY i.risk DESC;
