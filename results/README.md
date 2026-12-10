# 📊 results — протоколы измерений и результаты прогонов

Протоколы, полученные командами `./help` на реальных серверах (PostgreSQL 18.6, SQL Server 2019 LocalDB). На них ссылаются README работ и отчёты в [`../reports`](../reports).

[← к общему описанию проекта](../README.md)

| Файл | Работа | Как получен |
|---|---|---|
| [`indexes_v20_results.txt`](indexes_v20_results.txt), [`indexes_v22_results.txt`](indexes_v22_results.txt) | [«Индексы и замеры»](../big_db_indexes) — время запроса при всех сочетаниях индексов и ключей | `./help indexes measure 20\|22` |
| [`query_plan_v20_protocol.txt`](query_plan_v20_protocol.txt), [`query_plan_v22_protocol.txt`](query_plan_v22_protocol.txt), [`query_plan_restore_protocol.txt`](query_plan_restore_protocol.txt) | [сравнение планов запросов](../big_db_indexes) — задания 1–3 и возврат PRIMARY KEY | `./help indexes def 20`, `./help indexes def 22`, `./help indexes def restore` |
| [`backup_v20_protocol.txt`](backup_v20_protocol.txt), [`backup_v22_protocol.txt`](backup_v22_protocol.txt) | [Резервное копирование](../backup) — копирование и восстановление, пп. 1–10, сравнение `fc` | `./help backup all 20\|22` |
| [`backup/v20/`](backup/v20), [`backup/v22/`](backup/v22) | Резервное копирование — результаты контрольных задач `task0-01..03` до копирования | `./help backup tasks 0` |
| [`migration_results.txt`](migration_results.txt) | [Миграция](../migration) — задания на T-SQL и число строк после переноса | `./help migration …` |
| [`sql_reports_v20_results.txt`](sql_reports_v20_results.txt), [`sql_reports_v22_results.txt`](sql_reports_v22_results.txt) | [Отчёты SQL Server](../sql_server_reports) — премия и затраты на хранение с параметрами сценария | `./help sql_reports 1\|2 …` |
| [`clients_v20_results.txt`](clients_v20_results.txt), [`clients_v22_results.txt`](clients_v22_results.txt) | [Приложения](../clients) — программы C# и Python | `./help clients dotnet\|22 …` |
