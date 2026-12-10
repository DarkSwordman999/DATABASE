-- Сравнение планов запросов, задание 3: ввод индексов сценария, выполнение запроса с фиксацией времени
-- (5 раз и минимальное время), EXPLAIN ANALYZE того же запроса и проверка плана (def_plan_check.sql);
-- индексы называются defsuppliers_* / defcategory_* и остаются до запуска команды другого сценария
--   suppliers: ПРОДАЖА(товар) btree, ТОВАР(код) hash, ТОВАР(поставщик) hash, ПОСТАВЩИК(название) btree
--   category: ПРОДАЖА(товар) btree, ТОВАР(код) hash, ТОВАР(категория) hash, КАТЕГОРИЯ(наименование) hash
-- Запуск: ./help indexes def suppliers 3 [параметры]   ./help indexes def category 3 [параметры]
-- Пример: ./help indexes def suppliers 3 "ООО Турман" "ЧП Загорье"     ./help indexes def category 3 мебель
\set QUIET on
\ir def_config.sql
\ir def_drop_all.sql
\echo '=============================================================================='
\echo 'СЦЕНАРИЙ' :variant'. ЗАДАНИЕ 3. Индексы, время выполнения запроса 1), EXPLAIN ANALYZE'
\echo '=============================================================================='
\echo 'Ввод индексов (прежние индексы таблиц' :tbls 'удалены):'
\set ECHO queries
\if :is_primary
CREATE INDEX defsuppliers_продажа_товар ON ПРОДАЖА USING btree (товар);
CREATE INDEX defsuppliers_товар_код ON ТОВАР USING hash (код);
CREATE INDEX defsuppliers_товар_поставщик ON ТОВАР USING hash (поставщик);
CREATE INDEX defsuppliers_поставщик_название ON ПОСТАВЩИК USING btree (название);
\else
CREATE INDEX defcategory_продажа_товар ON ПРОДАЖА USING btree (товар);
CREATE INDEX defcategory_товар_код ON ТОВАР USING hash (код);
CREATE INDEX defcategory_товар_категория ON ТОВАР USING hash (категория);
CREATE INDEX defcategory_категория_наименование ON КАТЕГОРИЯ USING hash (наименование);
\endif
\set ECHO none
ANALYZE ПРОДАЖА;
ANALYZE ТОВАР;
\if :is_primary
ANALYZE ПОСТАВЩИК;
\else
ANALYZE КАТЕГОРИЯ;
\endif
\echo
\echo 'Индексы таблиц запроса после ввода (по системному каталогу pg_index):'
SELECT CASE t.relname WHEN 'ПРОДАЖА' THEN '1)' WHEN 'ТОВАР' THEN '2)' ELSE '3)' END AS "п.",
       t.relname AS "таблица", a.attname AS "поле", am.amname AS "тип", ic.relname AS "индекс"
  FROM pg_index i
       JOIN pg_class t     ON t.oid = i.indrelid
       JOIN pg_class ic    ON ic.oid = i.indexrelid
       JOIN pg_am am       ON am.oid = ic.relam
       JOIN pg_attribute a ON a.attrelid = t.oid AND a.attnum = i.indkey[0]
 WHERE t.relname = ANY (:'tbls'::text[])
 ORDER BY 1, ic.oid;
\ir def_show_query.sql
DROP TABLE IF EXISTS def_время;
CREATE TEMP TABLE def_время (№ serial, ms numeric);
\ir def_time_run.sql
\ir def_time_run.sql
\ir def_time_run.sql
\ir def_time_run.sql
\ir def_time_run.sql
\echo 'Время 5 выполнений запроса с индексами:'
\ir def_time_table.sql
\set min3 :min_ms
\echo
\echo 'EXPLAIN ANALYZE того же запроса, что и 5 замеров выше:'
EXPLAIN ANALYZE :q ;
\ir def_plan_check.sql
