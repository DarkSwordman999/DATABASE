-- «Индексы и замеры», этап 3: загрузка таблицы-справочника сценария из DATA/SOURCE (аналог COPY_товар)
-- (\copy не подставляет переменные psql, поэтому команда выбирается по сценарию)
-- Запуск (из корня проекта): ./help indexes copy products|stores      s.bat big_db_indexes\copy_ref.sql products
-- Пример: ./help indexes copy stores
\set ON_ERROR_STOP on
\set QUIET on
\ir config.sql
DELETE FROM :"ref_table";
\if :is_primary
\copy ТОВАР FROM 'DATA/SOURCE/goods' DELIMITER E'\t' ENCODING 'UTF8'
\else
\copy МАГАЗИН FROM 'DATA/SOURCE/shops' DELIMITER E'\t' ENCODING 'UTF8'
\endif
\set QUIET off
SELECT * FROM :"ref_table" ORDER BY код;
