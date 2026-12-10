-- Вывод текста запроса сценария (переменная :q из def_suppliers_query.sql или def_category_query.sql) перед результатом
-- и файла, в котором лежит запрос (переменная :q_file из def_config.sql)
\set q_hdr 'Текст запроса (файл ' :q_file '):'
\echo :q_hdr
\echo :q
\echo
