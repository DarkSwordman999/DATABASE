-- Индексы таблиц запроса варианта
-- Запуск: ./help indexes def 20|22 idx
-- Пример: ./help indexes def 22 idx
\set QUIET on
\ir def_config.sql
\set QUIET off
\echo '=== Вариант' :variant': индексы таблиц' :tbls '==='
\ir def_indexes.sql
