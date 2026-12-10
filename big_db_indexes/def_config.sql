-- Сравнение планов запросов: настройки сценария по первому параметру (suppliers или category, по умолчанию suppliers)
-- arg2, arg3 - параметры запроса: suppliers - названия двух поставщиков, category - категория товара
-- Пример: ./help indexes def suppliers 1 "ООО Турман" "ЧП Загорье"  (arg1 = suppliers, arg2, arg3 - поставщики)
-- Результат: variant, is_primary, p1, p2, tbls (таблицы запроса), q (текст запроса),
--            q_file (файл с текстом запроса)
\if :{?arg1} \else \set arg1 '' \endif
\if :{?arg2} \else \set arg2 '' \endif
\if :{?arg3} \else \set arg3 '' \endif
SELECT CASE WHEN :'arg1' IN ('suppliers', 'category') THEN :'arg1' ELSE 'suppliers' END AS variant \gset
SELECT :'variant' = 'suppliers' AS is_primary \gset
SET client_min_messages TO warning;
\pset footer off
\if :is_primary
    -- suppliers: таблицы ПРОДАЖА, ТОВАР, ПОСТАВЩИК
    SELECT coalesce(nullif(:'arg2', ''), 'ООО Турман') AS p1,
           coalesce(nullif(:'arg3', ''), 'ЧП Загорье') AS p2 \gset
    -- проверка параметров: оба поставщика есть в ПОСТАВЩИК и не совпадают
    SELECT CASE
             WHEN NOT EXISTS (SELECT 1 FROM ПОСТАВЩИК WHERE название = :'p1')
               THEN format('поставщик «%s» не найден в таблице ПОСТАВЩИК', :'p1')
             WHEN NOT EXISTS (SELECT 1 FROM ПОСТАВЩИК WHERE название = :'p2')
               THEN format('поставщик «%s» не найден в таблице ПОСТАВЩИК', :'p2')
             WHEN :'p1' = :'p2'
               THEN 'укажите двух разных поставщиков'
             ELSE ''
           END AS err \gset
    SELECT :'err' <> '' AS bad \gset
    \if :bad
        \echo 'ОШИБКА:' :err
        \echo 'Допустимые поставщики (пример: ./help indexes def suppliers 1 "ООО Турман" "ЧП Загорье"):'
        SELECT название AS "поставщик" FROM ПОСТАВЩИК ORDER BY название;
        \ir ../helper/abort.sql
    \endif
    \set tbls '{ПРОДАЖА,ТОВАР,ПОСТАВЩИК}'
    \set q_file big_db_indexes/def_suppliers_query.sql
    \ir def_suppliers_query.sql
\else
    -- category: таблицы ПРОДАЖА, ТОВАР, КАТЕГОРИЯ
    SELECT coalesce(nullif(:'arg2', ''), 'мебель') AS p1 \gset
    \set p2 ''
    -- проверка параметра: категория есть в КАТЕГОРИЯ, второго параметра нет
    SELECT CASE
             WHEN :'arg3' <> ''
               THEN format('для category нужен один параметр - категория, лишний: «%s»', :'arg3')
             WHEN NOT EXISTS (SELECT 1 FROM КАТЕГОРИЯ WHERE наименование = :'p1')
               THEN format('категория «%s» не найдена в таблице КАТЕГОРИЯ', :'p1')
             ELSE ''
           END AS err \gset
    SELECT :'err' <> '' AS bad \gset
    \if :bad
        \echo 'ОШИБКА:' :err
        \echo 'Допустимые категории (пример: ./help indexes def category 1 мебель):'
        SELECT наименование AS "категория" FROM КАТЕГОРИЯ ORDER BY наименование;
        \ir ../helper/abort.sql
    \endif
    \set tbls '{ПРОДАЖА,ТОВАР,КАТЕГОРИЯ}'
    \set q_file big_db_indexes/def_category_query.sql
    \ir def_category_query.sql
\endif
\if :{?check_only}
    \quit
\endif
SELECT count(*) < 100000 AS small FROM ПРОДАЖА \gset
\if :small
    \echo 'ВНИМАНИЕ: в ПРОДАЖА меньше 100 000 записей - сначала ./help indexes gen (2 млн записей)'
\endif
-- Независимость сценариев: таблицы ПРОДАЖА и ТОВАР общие, поэтому индексы другого сценария
-- (defcategory_* для suppliers, defsuppliers_* для category) и прежние query_plan_* удаляются перед любой командой сценария
SELECT coalesce(string_agg(ic.relname, ', ' ORDER BY ic.relname), '') AS other_idx
  FROM pg_index i
       JOIN pg_class t  ON t.oid = i.indrelid
       JOIN pg_class ic ON ic.oid = i.indexrelid
 WHERE t.relname IN ('ПРОДАЖА', 'ТОВАР', 'ПОСТАВЩИК', 'КАТЕГОРИЯ')
   AND (ic.relname LIKE 'zas\_%'
        OR (ic.relname ~ '^def(suppliers|category|[0-9]{2})_' AND ic.relname NOT LIKE 'def' || :'variant' || '\_%')) \gset
SELECT :'other_idx' <> '' AS has_other \gset
\if :has_other
    \echo 'Удалены индексы другого сценария:' :other_idx
    SELECT set_config('def.other', :'other_idx', false) AS none \gset
    DO $$
    DECLARE n text;
    BEGIN
        FOREACH n IN ARRAY string_to_array(current_setting('def.other'), ', ') LOOP
            EXECUTE format('DROP INDEX %I', n);
        END LOOP;
    END $$;
\endif
