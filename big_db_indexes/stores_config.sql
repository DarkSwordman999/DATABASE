-- «Индексы и замеры», сценарий stores
-- Таблица-справочник: МАГАЗИН (связь ПРОДАЖА.магазин -> МАГАЗИН.код)
-- Запрос (*): задание 1 SALES (сценарий stores) на объёмной таблице ПРОДАЖА
\set ref_table МАГАЗИН
\set ref_fk магазин
\set ref_pk МАГАЗИН_pkey
\set query_file stores_query.sql
-- запрос для EXPLAIN ANALYZE (этап 4) и доп. условие WHERE на поле справочника
\set join_query 'SELECT sum(ПРОДАЖА.количество) AS sum1 FROM ПРОДАЖА INNER JOIN МАГАЗИН ON МАГАЗИН.код = ПРОДАЖА.магазин'
\set where_cond 'WHERE МАГАЗИН.название = ''Весна'''
