-- Сравнение планов запросов: создание индексов задания 3 своего сценария (defsuppliers_* / defcategory_*) без замеров
-- и EXPLAIN ANALYZE; индексы другого сценария удаляются в def_config.sql
--   suppliers: ПРОДАЖА(товар) btree, ТОВАР(код) hash, ТОВАР(поставщик) hash, ПОСТАВЩИК(название) btree
--   category: ПРОДАЖА(товар) btree, ТОВАР(код) hash, ТОВАР(категория) hash, КАТЕГОРИЯ(наименование) hash
-- Уже существующие индексы не пересоздаются (IF NOT EXISTS)
-- Запуск: ./help indexes def suppliers|category idx_add
-- Пример: ./help indexes def suppliers idx_add      ./help indexes def category idx_add
\set QUIET on
\ir def_config.sql
\set QUIET off
\echo 'Сценарий' :variant': создание индексов задания 3 на таблицах' :tbls
\set ECHO queries
\if :is_primary
CREATE INDEX IF NOT EXISTS defsuppliers_продажа_товар ON ПРОДАЖА USING btree (товар);
CREATE INDEX IF NOT EXISTS defsuppliers_товар_код ON ТОВАР USING hash (код);
CREATE INDEX IF NOT EXISTS defsuppliers_товар_поставщик ON ТОВАР USING hash (поставщик);
CREATE INDEX IF NOT EXISTS defsuppliers_поставщик_название ON ПОСТАВЩИК USING btree (название);
\else
CREATE INDEX IF NOT EXISTS defcategory_продажа_товар ON ПРОДАЖА USING btree (товар);
CREATE INDEX IF NOT EXISTS defcategory_товар_код ON ТОВАР USING hash (код);
CREATE INDEX IF NOT EXISTS defcategory_товар_категория ON ТОВАР USING hash (категория);
CREATE INDEX IF NOT EXISTS defcategory_категория_наименование ON КАТЕГОРИЯ USING hash (наименование);
\endif
\set ECHO none
\set QUIET on
ANALYZE ПРОДАЖА;
ANALYZE ТОВАР;
\if :is_primary
ANALYZE ПОСТАВЩИК;
\else
ANALYZE КАТЕГОРИЯ;
\endif
\set QUIET off
\ir def_indexes.sql
