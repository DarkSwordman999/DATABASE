-- «Индексы и замеры», этап 3: индекс в ПРОДАЖА по полю-ссылке на таблицу-справочник сценария (аналог idx_1)
-- arg1 - сценарий (products|stores), arg2 - тип индекса (btree|hash, по умолчанию btree)
-- Запуск: ./help indexes idx1 products hash      s.bat big_db_indexes\idx_1.sql products hash
-- Пример: ./help indexes idx1 stores btree
\set ON_ERROR_STOP on
\set QUIET on
\ir config.sql
\if :{?arg2} \else \set arg2 '' \endif
SELECT CASE WHEN :'arg2' IN ('btree', 'hash') THEN :'arg2' ELSE 'btree' END AS idx_type \gset
\echo 'Индекс' :idx_name 'типа' :idx_type 'по полю ПРОДАЖА.':ref_fk
\set QUIET off
\timing on
DROP INDEX IF EXISTS :"idx_name";
CREATE INDEX :"idx_name" ON ПРОДАЖА USING :idx_type (:"ref_fk");
\timing off
SELECT pg_size_pretty(pg_relation_size(:'idx_name')) AS "размер индекса",
       pg_size_pretty(pg_total_relation_size('ПРОДАЖА')) AS "ПРОДАЖА с индексами";
\ir idx_names.sql
