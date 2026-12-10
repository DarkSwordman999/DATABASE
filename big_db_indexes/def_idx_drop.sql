-- Сравнение планов запросов: удаление индексов задания 3 своего сценария (defsuppliers_* / defcategory_*) с таблиц запроса;
-- прочие индексы и PRIMARY KEY не трогаются (все индексы удаляет def_drop_all.sql в заданиях 2 и 3)
-- Запуск: ./help indexes def suppliers|category idx_drop
-- Пример: ./help indexes def suppliers idx_drop      ./help indexes def category idx_drop
\set QUIET on
\ir def_config.sql
\set QUIET off
\set msg 'Сценарий ' :variant ': удаление индексов задания 3 (def' :variant '_*) с таблиц ' :tbls
\echo :msg
SELECT set_config('def.tables', :'tbls', false) AS none,
       set_config('def.own', 'def' || :'variant' || '\_%', false) AS none2 \gset
DO $$
DECLARE r record;
BEGIN
    FOR r IN SELECT i.indexrelid::regclass AS idx
               FROM pg_index i
                    JOIN pg_class t  ON t.oid = i.indrelid
                    JOIN pg_class ic ON ic.oid = i.indexrelid
              WHERE t.relname = ANY (current_setting('def.tables')::text[])
                AND ic.relname LIKE current_setting('def.own') LOOP
        EXECUTE format('DROP INDEX %s', r.idx);
    END LOOP;
END $$;
\ir def_indexes.sql
