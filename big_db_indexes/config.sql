-- Выбор сценария «Индексы и замеры» по первому параметру (20 или 22, по умолчанию 20)
-- и загрузка его настроек из vNN_config.sql
-- Пример: ./help indexes time 22  (arg1 = 22 - настройки из v22_config.sql)
\if :{?arg1} \else \set arg1 '' \endif
SELECT CASE WHEN :'arg1' IN ('20', '22') THEN :'arg1' ELSE '20' END AS variant \gset
\set cfg v :variant _config.sql
\ir :cfg
SELECT :'variant' = '20' AS is_v20 \gset
\set idx_name ПРОДАЖА_ :ref_fk _idx
-- файлы с текстом запросов (для вывода вместе с текстом запроса):
-- запрос (*) - query_path, запрос EXPLAIN (join_query, where_cond) - cfg_path
\set query_path big_db_indexes/ :query_file
\set cfg_path big_db_indexes/ :cfg
