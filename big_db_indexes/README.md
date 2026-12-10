# ⏱️ big_db_indexes — Индексы и замеры: время запросов в объёмной БД и индексы

В этом разделе измеряется время выполнения запросов в объёмной базе PostgreSQL. Таблица `ПРОДАЖА` базы [SALES](../DATA) увеличивается до 2 000 000 записей. Запрос (*) измеряется при разных индексах и ключах, а план разбирается командой `EXPLAIN ANALYZE`. Файлы `def_*.sql` — сравнение планов запросов.

[← к общему описанию проекта](../README.md)

## Сценарии

| | Сценарий products | Сценарий stores |
|---|---|---|
| Таблица-справочник | `ТОВАР` | `МАГАЗИН` |
| Поле-ссылка в `ПРОДАЖА` | `товар` | `магазин` |
| Условие запроса (*) с WHERE | `ТОВАР.категория = 1` (половина товаров) | `МАГАЗИН.название = 'Весна'` (1 магазин из 5) |

## Файлы

| Файл | Назначение |
|---|---|
| [`add_data.sql`](add_data.sql) | `ПРОДАЖА`: N псевдослучайных записей (по умолчанию 2 000 000) |
| [`restore_sales.sql`](restore_sales.sql) | вернуть 1000 записей SALES |
| [`tablespace.sql`](tablespace.sql) | вынести `ПРОДАЖА` в табличное пространство (по умолчанию `D:/PG_TBS`) |
| [`config.sql`](config.sql), [`products_config.sql`](products_config.sql), [`stores_config.sql`](stores_config.sql) | настройки сценария: справочник, поле-ссылка, условие |
| [`products_query.sql`](products_query.sql), [`stores_query.sql`](stores_query.sql) | запрос (*) сценария |
| [`time_current.sql`](time_current.sql) (`_run`, `_rep`) | время по `CURRENT_TIME`, N замеров |
| [`time_timing.sql`](time_timing.sql) (`_rep`) | время по `\timing on`, N замеров |
| [`idx_names.sql`](idx_names.sql), [`idx_1.sql`](idx_1.sql), [`idx_0.sql`](idx_0.sql) | показать / создать (btree или hash) / удалить индекс `ПРОДАЖА` по полю-ссылке |
| [`create_ref0.sql`](create_ref0.sql), [`create_ref1.sql`](create_ref1.sql), [`copy_ref.sql`](copy_ref.sql) | справочник с PRIMARY KEY / без него / перезагрузка из `DATA/SOURCE` |
| [`explain.sql`](explain.sql) | `EXPLAIN` и `EXPLAIN ANALYZE` (с WHERE и без) |
| [`measure.sql`](measure.sql) | протокол замеров по всем сочетаниям → [`../results/indexes_<профиль>_results.txt`](../results) |

## Запуск

```powershell
./help indexes gen                 # 2 млн записей в ПРОДАЖА (./help indexes gen 500000 - другое число)
./help indexes tbs D:/PG_TBS       # табличное пространство
./help indexes time products 5           # время запроса (*) по CURRENT_TIME, 5 замеров;   ./help indexes time stores 10
./help indexes timing stores           # время по \timing on
./help indexes idx1 products btree       # индекс ПРОДАЖА по полю-ссылке;  ./help indexes idx1 stores hash
./help indexes idx products              # индексы ПРОДАЖА и справочника;  ./help indexes idx0 stores - удалить
./help indexes pk0 products              # справочник без PRIMARY KEY;     ./help indexes pk1 stores - с ключом
./help indexes explain products 1        # EXPLAIN ANALYZE с WHERE;        ./help indexes explain stores
./help indexes measure stores 3        # протокол замеров, 3 прогона
./help indexes results products          # показать протокол
./help indexes restore             # вернуть данные SALES
```

## Результаты замеров

`ПРОДАЖА` — 2 000 000 записей (100 MB) в табличном пространстве на диске D:. Время запроса (*): **≈3.1 с** (products), **≈4.2 с** (stores) — в требуемом диапазоне 0.5–10 с. Протоколы: [`../results/indexes_products_results.txt`](../results/indexes_products_results.txt), [`../results/indexes_stores_results.txt`](../results/indexes_stores_results.txt).

- **products**: условие отбирает половину строк, поэтому индексы по полю-ссылке на время практически не влияют (≈1.8 с без условия, ≈1.2 с с условием);
- **stores**: btree-индекс по `ПРОДАЖА.магазин` даёт лучшее время — **344 мс** против 467 мс без индекса;
- без PRIMARY KEY справочника растёт оценка стоимости (cost): планировщик не знает об уникальности ключа;
- hash-индекс по полю с 5–10 различными значениями строится несколько минут на 2 млн строк (длинные цепочки переполнения) — для таких полей он непригоден.

## 🛡️ Сравнение планов запросов (`def_*.sql`)

| | Сценарий products | Сценарий stores |
|---|---|---|
| Запрос 1) | суммарная выручка двух поставщиков с заданными именами | суммарная выручка от продажи товаров категории |
| Задание 2 | без индексов в `ПРОДАЖА`, `ТОВАР`, `ПОСТАВЩИК`: показ «индексов 0» и проверка плана — индексы не используются; 5 замеров, минимум | только `ПРОДАЖА(товар)` btree, 5 замеров, минимум |
| Задание 3 | `ПРОДАЖА(товар)` btree, `ТОВАР(код, поставщик)` hash, `ПОСТАВЩИК(название)` btree | `ПРОДАЖА(товар)` btree, `ТОВАР(код, категория)` hash, `КАТЕГОРИЯ(наименование)` hash |
| Последний прогон | задание 2 — 482 мс, задание 3 — 480 мс, EXPLAIN ANALYZE — 613 мс | задание 2 — 537 мс, задание 3 — 539 мс, EXPLAIN ANALYZE — 673 мс |

```powershell
./help indexes def suppliers                                   # задания 1-3 подряд (по умолч. "ООО Турман" "ЧП Загорье")
./help indexes def category all мебель
./help indexes def suppliers 2 "ООО Турман" "ЧП Загорье"       # одно задание: 1, 2 или 3;   ./help indexes def category 3 мебель
./help indexes def suppliers idx                               # индексы таблиц запроса;    ./help indexes def category idx_drop|idx_add
./help indexes def restore                              # после защиты: вернуть PRIMARY KEY
```

Сценарии независимы: индексы задания 3 называются `defsuppliers_*` и `defcategory_*`, и любая команда сценария сама удаляет индексы другого сценария ([`def_config.sql`](def_config.sql)) — таблицы `ПРОДАЖА` и `ТОВАР` общие. Индексы планировщик не использует: условие отбирает 40–50 % строк `ПРОДАЖА`, поэтому Parallel Seq Scan + Hash Join дешевле; это показывает проверка плана [`def_plan_check.sql`](def_plan_check.sql).

| Файл | Назначение |
|---|---|
| [`def_z_all.sql`](def_z_all.sql), [`def_z1_query.sql`](def_z1_query.sql), [`def_z2_noidx.sql`](def_z2_noidx.sql), [`def_z3_idx.sql`](def_z3_idx.sql) | задания 1–3 и итоговое сравнение |
| [`def_config.sql`](def_config.sql), [`def_check_args.sql`](def_check_args.sql) | параметры сценария и их проверка, удаление индексов другого сценария |
| [`def_suppliers_query.sql`](def_suppliers_query.sql), [`def_category_query.sql`](def_category_query.sql) | запрос 1) с подставленными параметрами |
| [`def_time_run.sql`](def_time_run.sql), [`def_time_table.sql`](def_time_table.sql), [`def_plan_check.sql`](def_plan_check.sql) | замер, таблица замеров с минимумом, узлы плана и индексы |
| [`def_drop_all.sql`](def_drop_all.sql), [`def_idx_add.sql`](def_idx_add.sql), [`def_idx_drop.sql`](def_idx_drop.sql), [`def_show_idx.sql`](def_show_idx.sql), [`def_indexes.sql`](def_indexes.sql), [`def_restore.sql`](def_restore.sql) | работа с индексами и восстановление PRIMARY KEY |
| [`def_show_query.sql`](def_show_query.sql) | вывод текста запроса и файла, где он лежит |

Протоколы: [`../results/query_plan_suppliers_protocol.txt`](../results/query_plan_suppliers_protocol.txt), [`../results/query_plan_category_protocol.txt`](../results/query_plan_category_protocol.txt), [`../results/query_plan_restore_protocol.txt`](../results/query_plan_restore_protocol.txt). Отчёты защиты и листинг программы — [`../reports/query_plans`](../reports/query_plans).
