# Приложения для работы с SALES

Два приложения читают базу SALES после [переноса в SQL Server](../migration/). Клиент на C# строит отчёт по продажам, клиент на Python — по расходам покупателей. Период и фильтр можно задать при запуске.

[← к общему описанию проекта](../README.md)

## Сценарии

| | C# ([C#](dotnet/)) | Python ([Python](python/)) |
|---|---|---|
| Величина | количество проданных товаров, шт | затраты клиентов (`количество × цена2`) |
| Признак 1 / признак 2 | категория товара / квартал | поставщик / декада месяца |
| Период по умолчанию | 01.07.2019 – 30.06.2023 | 01.10.2021 – 31.01.2024 |
| Программа | [`dotnet/SalesReport.cs`](dotnet/SalesReport.cs) (.NET Framework 4, `System.Data.SqlClient`) | [`python/sales_report.py`](python/sales_report.py) (`pyodbc`, «ODBC Driver 17 for SQL Server») |
| Сборка / запуск | [`dotnet/cs.bat`](dotnet/cs.bat) → `SalesReport.exe`, [`dotnet/run.bat`](dotnet/run.bat) | [`python/run.bat`](python/run.bat), зависимости — [`python/requirements.txt`](python/requirements.txt) |

Сервер по умолчанию — `(localdb)\MSSQLLocalDB` с Windows-аутентификацией; другой сервер задаётся переменной окружения `CLIENTS_SERVER` (в обоих сценариях). Собранный `SalesReport.exe` в git не хранится.

## Запуск

```powershell
./help clients build                                  # компиляция программы C# (SalesReport.cs)
./help clients dotnet                                     # период по умолчанию, все категории
./help clients dotnet 01.07.2019 30.06.2023 мебель
./help clients python                                     # нужен pip install -r clients/python/requirements.txt)
./help clients python 01.10.2021 31.01.2024 "ООО Турман"
```

В таблицах «Всего» показывает сумму группы, а «Итого» — сумму по всей выборке. Строка «Итого» выводится без вертикальных разделителей. При выборе категории программа C# указывает её над таблицей и выводит только квартал и количество. Python подбирает ширину колонок по данным и выравнивает суммы по правому краю.

Оба сценария Windows переключают консоль на UTF-8. Программы передают кириллицу в SQL Server строковыми параметрами Unicode и выводят результаты в UTF-8, в том числе при перенаправлении в файл.

Категория и поставщик проверяются до запуска по данным в MS SQL Server ([`../migration/check_db.sql`](../migration/check_db.sql)). Результаты прогонов — [`../results/clients_dotnet_results.txt`](../results/clients_dotnet_results.txt), [`../results/clients_python_results.txt`](../results/clients_python_results.txt).
