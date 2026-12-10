-- Индексы и замеры: вынос объёмной таблицы ПРОДАЖА на отдельный диск (табличное пространство)
-- Нужен, если на диске с каталогом данных сервера мало места.
-- Запуск: ./help indexes tbs [каталог]   (по умолчанию D:/PG_TBS)
-- Пример: ./help indexes tbs D:/PG_TBS
-- Каталог должен существовать, а служба PostgreSQL (NETWORK SERVICE) должна иметь права на запись:
--   icacls D:\PG_TBS /grant "*S-1-5-20:(OI)(CI)F"
\set ON_ERROR_STOP on
\if :{?arg1} \else \set arg1 '' \endif
SELECT CASE WHEN :'arg1' > '' THEN :'arg1' ELSE 'D:/PG_TBS' END AS tbs_dir \gset

-- Reuse an existing tablespace at the requested Windows path.
SELECT coalesce((
    SELECT spcname
    FROM pg_tablespace
    WHERE lower(replace(pg_tablespace_location(oid), chr(92), '/'))
          = lower(replace(:'tbs_dir', chr(92), '/'))
), 'indexes_tbs') AS tbs_name \gset
SELECT NOT EXISTS (
    SELECT 1 FROM pg_tablespace WHERE spcname = :'tbs_name'
) AS need_tbs \gset
\if :need_tbs
    CREATE TABLESPACE :"tbs_name" LOCATION :'tbs_dir';
\endif

-- Новые таблицы, индексы и временные файлы запросов.
ALTER DATABASE sales SET default_tablespace = :'tbs_name';
ALTER DATABASE sales SET temp_tablespaces = :'tbs_name';

-- UNLOGGED: изменения ПРОДАЖА не пишутся в журнал WAL (он остаётся на системном диске)
ALTER TABLE ПРОДАЖА SET TABLESPACE :"tbs_name";
ALTER TABLE ПРОДАЖА SET UNLOGGED;

SELECT spcname AS "табличное пространство", pg_tablespace_location(oid) AS "каталог"
  FROM pg_tablespace WHERE spcname = :'tbs_name';
SELECT relname AS "таблица",
       CASE relpersistence WHEN 'u' THEN 'UNLOGGED' ELSE 'LOGGED' END AS "журналирование",
       coalesce((SELECT spcname FROM pg_tablespace WHERE oid = reltablespace), 'pg_default') AS "табл. пространство"
  FROM pg_class WHERE relname = 'ПРОДАЖА';
