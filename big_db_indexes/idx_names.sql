-- «Индексы и замеры», этап 3: индексы таблицы ПРОДАЖА и таблицы-справочника сценария (аналог idx_names)
-- Показывает как созданные пользователем индексы, так и автоматические (для PRIMARY KEY)
-- Запуск: ./help indexes idx products|stores      s.bat big_db_indexes\idx_names.sql products
-- Пример: ./help indexes idx products
\set QUIET on
\ir config.sql
\set QUIET off
SELECT tablename AS "таблица", indexname AS "индекс", indexdef AS "определение"
  FROM pg_indexes
 WHERE tablename IN ('ПРОДАЖА', :'ref_table')
 ORDER BY tablename, indexname;
