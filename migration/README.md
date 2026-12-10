# Миграция SALES в SQL Server

При переносе в SQL Server таблицы базы [SALES](../DATA) выгружаются `pg_dump`, структура переводится в T-SQL фильтром `sel2.exe`, данные загружаются `BULK INSERT`; задания [SALES](../tasks) переписаны на T-SQL. Папка также содержит общие для миграция, отчёты SQL Server и приложения настройки подключения к MS SQL Server.

[← к общему описанию проекта](../README.md)

## Файлы

| Файл / папка | Назначение |
|---|---|
| [`config.bat`](config.bat) | подключение к MS SQL Server (по умолчанию LocalDB с Windows-аутентификацией; для сервера в сети — `-S адрес\SQLEXPRESS,1433 -U ... -P ...`), используется в Миграция и Отчёты SQL Server |
| [`s.bat`](s.bat) | сценарий T-SQL с параметрами `arg1`…`arg5` (sqlcmd, база SALES) |
| [`s_TCP.bat`](s_TCP.bat), [`s0.bat`](s0.bat) | сценарий T-SQL по TCP / консоль sqlcmd |
| [`SETUP/`](SETUP) | проверка сервера: база NEW1, таблица temp1 |
| [`COPY/`](COPY) | перенос базы: `create_DB` (база SALES, сортировка `Cyrillic_General_CI_AS`), `pg_dump_data.bat` / `pg_dump_str.bat` (данные и структура таблицы), `sel2.cpp` и `make_sel2.bat` (фильтр структуры в T-SQL), `BULK_` (шаблон загрузки, `CODEPAGE = '1251'`), `copy_to_MS_SQL.bat` (все таблицы), `disp.bat` (проверка), `select_` (шаблон выборки) |
| [`tasks/`](tasks) | задания SALES сценариев 20 и 22 на T-SQL |
| [`check_db.sql`](check_db.sql) | проверка параметров команд миграция, отчёты SQL Server и приложения по данным в MS SQL Server (категория, поставщик, товар, сотрудник …) |

Выгрузки `cr_*.txt`, `d_*.txt` и собранный `sel2.exe` в git не хранятся.

## Запуск

```powershell
./help migration setup               # проверка сервера
./help migration sel2                # собрать sel2.exe
./help migration createdb            # база SALES в MS SQL Server
./help migration copy                # скопировать все таблицы
./help migration disp                # проверить скопированные таблицы
./help migration v20 1               # задания на T-SQL (параметры - как ./help v20|v22)
./help migration v22 1 01.07.2019 30.06.2023 "ООО Турман"
./help migration v22 2 2018 2022 зима
./help migration console             # консоль sqlcmd
```

Из `cmd`: `migration\s.bat migration\tasks\v20_task1.sql 21.08.2020 20.08.2023 мебель`. sqlcmd не принимает пустые значения `-v`, поэтому `s.bat` добавляет к параметрам префикс `#`, который сценарий отбрасывает.

## Проверка переноса

Сценарии из [`def/`](def) используют `КАТЕГОРИЯ` для сценария 20 и `КЛИЕНТ` для сценария 22. Структура, данные и акт времени сохраняются в `migration/def/work/`. Перед полным прогоном нужна настроенная база SALES в MS SQL Server и собранный фильтр `./help migration sel2`. Перед удалением таблицы полный прогон и отдельная команда `drop` создают и проверяют полную резервную копию SALES.

```powershell
./help migration def 20       # все три этапа для КАТЕГОРИЯ
./help migration def 22       # все три этапа для КЛИЕНТ
./help migration def dump 22  # только выгрузка КЛИЕНТ
./help migration def drop     # удалить таблицу в MS SQL Server
./help migration def dump     # выгрузить структуру и данные из PostgreSQL, записать акт времени
./help migration def create   # создать таблицу, загрузить данные и сверить число строк
./help migration def count    # показать число строк в обеих СУБД
./help migration def rollback 20  # вернуть SALES к состоянию перед последним удалением для сценария 20
./help migration def restore  # заново скопировать все таблицы из PostgreSQL
```

Команды `drop`, `dump`, `create` и `count` принимают номер сценария. По умолчанию используется 20.

Копии хранятся в `migration/def/work/before_20.bak` и `migration/def/work/before_22.bak`. Следующее удаление для того же сценария заменяет его копию. Откат отключает активные подключения к SALES и восстанавливает всю базу, включая таблицы вне задания. Изменения, сделанные после копирования, будут потеряны. Для отката нужна копия, созданная до удаления. Службе SQL Server нужен доступ к каталогу `migration/def/work/`.

В Git Bash под Windows те же команды запускаются через `./h`.

## Результаты

Все 10 таблиц скопированы с тем же числом строк (`ПРОДАЖА` — 1000, `ПОСТАВКА` — 352, …); результаты всех четырёх заданий на T-SQL совпадают с PostgreSQL — [`../results/migration_results.txt`](../results/migration_results.txt). База SALES из этой работы используется в [Отчёты SQL Server](../sql_server_reports) и [Приложения](../clients).
