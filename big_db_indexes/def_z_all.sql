-- Сравнение планов запросов: задания 1-3 подряд и итоговое сравнение времени
-- Запуск: ./help indexes def suppliers [all] [параметры]   ./help indexes def category [all] [параметры]
-- Пример: ./help indexes def suppliers all "ООО Турман" "ЧП Загорье"   ./help indexes def category all мебель
\ir def_z1_query.sql
\ir def_z2_noidx.sql
\ir def_z3_idx.sql
\echo '=============================================================================='
\echo 'ИТОГ: время выполнения запроса 1)'
\echo '=============================================================================='
\if :is_primary
\set note2 'без индексов, минимум из 5'
\else
\set note2 'с индексом ПРОДАЖА(товар) btree, минимум из 5'
\endif
\set note3 'с индексами задания 3, минимум из 5'
SELECT 'задание 2' AS "задание", :'note2' AS "условия", :'min2'::numeric AS "время, мс"
UNION ALL
SELECT 'задание 3', :'note3', :'min3'::numeric;
