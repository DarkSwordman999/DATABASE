-- «Индексы и замеры», этап 2а: время выполнения запроса (*) по CURRENT_TIME, arg2 повторов (по умолчанию 5)
-- Запуск: ./help indexes time products|stores [замеров]     s.bat big_db_indexes\time_current.sql products [замеров]
-- Пример: ./help indexes time products 5     ./help indexes time stores 10
\set ON_ERROR_STOP on
\set QUIET on
\ir config.sql
\if :{?arg2} \else \set arg2 '' \endif
SELECT CASE WHEN :'arg2' ~ '^[1-9][0-9]*$' THEN :'arg2' ELSE '5' END AS runs \gset
\echo
\echo '=== «Индексы и замеры» / Сценарий' :variant '/ Этап 2а: CURRENT_TIME ==='
\echo 'Запрос (*): файл' :query_path '  замеров:' :runs '  строк в ПРОДАЖА:'
SELECT count(*) AS "строк ПРОДАЖА" FROM ПРОДАЖА;

CREATE TEMP TABLE indexes_время (№ serial, секунды numeric);
\set run_no 0
\ir time_current_rep.sql

SELECT №::text AS "замер", ROUND(секунды, 6) AS "время, с" FROM indexes_время
UNION ALL
SELECT 'среднее', ROUND(avg(секунды), 6) FROM indexes_время;
