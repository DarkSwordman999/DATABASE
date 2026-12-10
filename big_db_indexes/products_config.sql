-- «Индексы и замеры», сценарий products
-- Таблица-справочник: ТОВАР (связь ПРОДАЖА.товар -> ТОВАР.код)
-- Запрос (*): аналог задания 1 SALES (сценарий products) на объёмной таблице ПРОДАЖА
\set ref_table ТОВАР
\set ref_fk товар
\set ref_pk ТОВАР_pkey
\set query_file products_query.sql
-- запрос для EXPLAIN ANALYZE (этап 4) и доп. условие WHERE на поле справочника
\set join_query 'SELECT sum(ПРОДАЖА.количество * ТОВАР.цена2) AS sum1 FROM ПРОДАЖА INNER JOIN ТОВАР ON ТОВАР.код = ПРОДАЖА.товар'
\set where_cond 'WHERE ТОВАР.категория = 1'
