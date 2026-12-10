-- «Индексы и замеры», этап 3: удаление индекса ПРОДАЖА по полю-ссылке на таблицу-справочник (аналог idx_0)
-- Запуск: ./help indexes idx0 products|stores      s.bat big_db_indexes\idx_0.sql products
-- Пример: ./help indexes idx0 stores
\set ON_ERROR_STOP on
\set QUIET on
\ir config.sql
\set QUIET off
DROP INDEX IF EXISTS :"idx_name";
SELECT pg_size_pretty(pg_total_relation_size('ПРОДАЖА')) AS "ПРОДАЖА с индексами";
\ir idx_names.sql
