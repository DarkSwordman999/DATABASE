# 📊 results — протоколы измерений и результаты прогонов

Протоколы, полученные командами `./help` на реальных серверах (PostgreSQL 18.6, SQL Server 2019 LocalDB). На них ссылаются README работ и отчёты в [`../reports`](../reports).

[← к общему описанию проекта](../README.md)

| Файл | Работа | Как получен |
|---|---|---|
| [`indexes_products_results.txt`](indexes_products_results.txt), [`indexes_stores_results.txt`](indexes_stores_results.txt) | [«Индексы и замеры»](../big_db_indexes) — время запроса при всех сочетаниях индексов и ключей | `./help indexes measure products\|stores` |
| [`query_plan_suppliers_protocol.txt`](query_plan_suppliers_protocol.txt), [`query_plan_category_protocol.txt`](query_plan_category_protocol.txt), [`query_plan_restore_protocol.txt`](query_plan_restore_protocol.txt) | [сравнение планов запросов](../big_db_indexes) — задания 1–3 и возврат PRIMARY KEY | `./help indexes def suppliers`, `./help indexes def category`, `./help indexes def restore` |
| [`backup_single_protocol.txt`](backup_single_protocol.txt), [`backup_multipart_protocol.txt`](backup_multipart_protocol.txt) | [Резервное копирование](../backup) — копирование и восстановление, пп. 1–10, сравнение `fc` | `./help backup all single\|multipart` |
| [`backup/single/`](backup/single), [`backup/multipart/`](backup/multipart) | Резервное копирование — результаты контрольных задач `task0-01..03` до копирования | `./help backup tasks 0` |
| [`migration_results.txt`](migration_results.txt) | [Миграция](../migration) — задания на T-SQL и число строк после переноса | `./help migration …` |
| [`sql_reports_boundary_results.txt`](sql_reports_boundary_results.txt), [`sql_reports_invalid_results.txt`](sql_reports_invalid_results.txt) | [Отчёты SQL Server](../sql_server_reports) — премия и затраты на хранение с параметрами сценария | `./help sql_reports 1\|2 …` |
| [`clients_dotnet_results.txt`](clients_dotnet_results.txt), [`clients_python_results.txt`](clients_python_results.txt) | [Приложения](../clients) — программы C# и Python | `./help clients dotnet\|22 …` |
