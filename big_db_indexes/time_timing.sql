-- «Индексы и замеры», этап 2б: время выполнения запроса (*) командой \timing on, arg2 повторов (по умолчанию 5)
-- (аналог time05b). Время выводится psql после каждого запроса.
-- Запуск: ./help indexes timing products|stores [замеров]   s.bat big_db_indexes\time_timing.sql products [замеров]
-- Пример: ./help indexes timing products 5     ./help indexes timing stores 10
\set ON_ERROR_STOP on
\set QUIET on
\ir config.sql
\if :{?arg2} \else \set arg2 '' \endif
SELECT CASE WHEN :'arg2' ~ '^[1-9][0-9]*$' THEN :'arg2' ELSE '5' END AS runs \gset
\echo
\echo '=== «Индексы и замеры» / Сценарий' :variant '/ Этап 2б: psql timing ==='
\echo '--- результат запроса (*), файл' :query_path '---'
\ir :query_file
\echo '---' :runs 'замеров (вывод строк отключён) ---'
\set run_no 0
\o NUL
\ir time_timing_rep.sql
\o
