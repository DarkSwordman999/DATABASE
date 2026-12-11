# Запуск и проверка SALES

Для основного сценария нужны PostgreSQL и команды `createdb` и `psql`. Для исторического импорта и теста двух касс также нужен Python 3. Импорт требует PostgreSQL 15 или новее. Используйте роль с правом создать тестовую базу и схемы. При необходимости задайте `PGHOST`, `PGPORT` и `PGUSER`.

## Запуск из свежего клона

Откройте корень репозитория в PowerShell. Команды рассчитаны на новое имя базы `sales_demo`.

```powershell
createdb sales_demo
$env:PGDATABASE = 'sales_demo'
./help.cmd db
./help.cmd counts
./help.cmd catalog install
./help.cmd catalog check
./help.cmd supply-by-category
./help.cmd revenue-by-supplier
```

Начальная загрузка требует пустую схему `public`. После загрузки в `ПРОДАЖА` ожидается 1 000 строк, в `ПОСТАВКА` — 352. В Git Bash на Windows эквивалент справочника команд — `./h`. [Команды проекта](../helper/)

## Исторические данные

Скачайте архив **Download All** со [страницы набора](https://doi.org/10.17632/27x8mjm8k4.1).

```powershell
python retail_history/load.py sales_demo 'C:/path/to/retail.zip'
```

После загрузки проверьте число строк через `psql -d sales_demo`.

```sql
SELECT count(*) FROM sales_retail.sales;
SELECT count(*) FROM sales_retail.inventory;
```

Ожидается 125 751 и 284 755 строк соответственно. Повторный запуск заменяет обе исторические таблицы и сохраняет число строк. При несовпадении SHA-256 скачайте архив заново. [Состав архива и пример запроса](../retail_history/)

## Продажа с двух касс

В той же выделенной тестовой базе установите кассовую схему один раз и запустите тест.

```powershell
psql -X -v ON_ERROR_STOP=1 -d sales_demo -f operations/install.sql
python operations/test_concurrent_sale.py sales_demo
```

Ожидается `OK`. Тест создаёт тестовый остаток на свободной паре магазина и товара, проверяет блокировку второй кассы, нулевой остаток и единственный чек, затем удаляет тестовые записи.

## Дополнительные сценарии

[Индексы и замеры](performance.md) запускайте в отдельной копии демонстрационной базы. Для сценариев архивирования в RAR нужен `Rar.exe`. Для миграции и отчётов T-SQL нужна настроенная среда SQL Server и `sqlcmd`. [Архивирование](../backup/) · [SQL Server](../migration/)
