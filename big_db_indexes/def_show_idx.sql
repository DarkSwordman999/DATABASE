-- Индексы таблиц запроса сценария
-- Запуск: ./help indexes def suppliers|category idx
-- Пример: ./help indexes def category idx
\set QUIET on
\ir def_config.sql
\set QUIET off
\echo '=== Сценарий' :variant': индексы таблиц' :tbls '==='
\ir def_indexes.sql
