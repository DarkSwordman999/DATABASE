-- Выбор сценария «Индексы и замеры» по первому параметру (products или stores, по умолчанию products)
-- и загрузка его настроек из products_config.sql или stores_config.sql
-- Пример: ./help indexes time stores  (arg1 = stores - настройки из stores_config.sql)
\if :{?arg1} \else \set arg1 '' \endif
SELECT CASE WHEN :'arg1' IN ('products', 'stores') THEN :'arg1' ELSE 'products' END AS variant \gset
\set cfg :variant _config.sql
\ir :cfg
SELECT :'variant' = 'products' AS is_primary \gset
\set idx_name ПРОДАЖА_ :ref_fk _idx
-- файлы с текстом запросов (для вывода вместе с текстом запроса):
-- запрос (*) - query_path, запрос EXPLAIN (join_query, where_cond) - cfg_path
\set query_path big_db_indexes/ :query_file
\set cfg_path big_db_indexes/ :cfg
