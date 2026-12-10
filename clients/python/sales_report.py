"""Приложения, сценарий python (Python): распределение суммы затрат клиентов (количество × цена2)
по поставщику (Признак 1) и декаде месяца (Признак 2)
за период [01.10.2021, 31.01.2024] по данным базы SALES в MS SQL Server.

Запуск:  python sales_report.py [дата1 дата2 [поставщик]]      (даты - ДД.ММ.ГГГГ)
    python sales_report.py                                    - период по умолчанию, все поставщики
    python sales_report.py 01.01.2022 31.12.2022              - заданный период, все поставщики
    python sales_report.py 01.10.2021 31.01.2024 "ООО Турман" - только один поставщик
Сервер задаётся переменной окружения CLIENTS_SERVER
(по умолчанию (localdb)\\MSSQLLocalDB, Windows-аутентификация).
Доступ к СУБД - модуль pyodbc через драйвер «ODBC Driver 17 for SQL Server».
"""
import os
import sys
from datetime import date, datetime
from decimal import Decimal
from itertools import groupby

import pyodbc

DEFAULT_SERVER = r"(localdb)\MSSQLLocalDB"
DRIVER = "ODBC Driver 17 for SQL Server"
DECADES = {1: "1-я (1-10)", 2: "2-я (11-20)", 3: "3-я (21-31)"}

# Признак 1 - название поставщика, Признак 2 - номер декады месяца,
# Величина - сумма затрат клиентов. Параметры: границы периода и поставщик (NULL - все).
QUERY = """
SELECT ПОСТАВЩИК.название,
       CASE WHEN DAY(ПРОДАЖА.дата) <= 10 THEN 1
            WHEN DAY(ПРОДАЖА.дата) <= 20 THEN 2
            ELSE 3 END                          AS декада,
       SUM(ПРОДАЖА.количество * ТОВАР.цена2)    AS затраты
FROM ПРОДАЖА
     INNER JOIN ТОВАР     ON ТОВАР.код = ПРОДАЖА.товар
     INNER JOIN ПОСТАВЩИК ON ПОСТАВЩИК.код = ТОВАР.поставщик
WHERE CAST(ПРОДАЖА.дата AS date) BETWEEN ? AND ?
  AND (? IS NULL OR ПОСТАВЩИК.название = ?)
GROUP BY ПОСТАВЩИК.название,
         CASE WHEN DAY(ПРОДАЖА.дата) <= 10 THEN 1
              WHEN DAY(ПРОДАЖА.дата) <= 20 THEN 2
              ELSE 3 END
ORDER BY ПОСТАВЩИК.название, декада
"""


def parse_args(argv):
    """Границы периода и значение Признака 1 из параметров командной строки."""
    d1, d2, provider = date(2021, 10, 1), date(2024, 1, 31), None
    if len(argv) == 1 or len(argv) > 3:
        raise ValueError("Использование: python sales_report.py [дата1 дата2 [поставщик]]")
    if len(argv) >= 2:
        try:
            d1 = datetime.strptime(argv[0], "%d.%m.%Y").date()
            d2 = datetime.strptime(argv[1], "%d.%m.%Y").date()
        except ValueError:
            raise ValueError("ОШИБКА: даты задаются в формате ДД.ММ.ГГГГ")
    if len(argv) == 3 and argv[2].strip():
        provider = argv[2].strip()
    return d1, d2, provider


def load(d1, d2, provider):
    """Выполнение параметризованного запроса к MS SQL Server."""
    server = os.environ.get("CLIENTS_SERVER", DEFAULT_SERVER)
    conn_str = (f"DRIVER={{{DRIVER}}};SERVER={server};DATABASE=SALES;"
                "Trusted_Connection=yes")
    with pyodbc.connect(conn_str) as conn:
        cursor = conn.cursor()
        cursor.execute(QUERY, d1, d2, provider, provider)
        return [(row[0], row[1], Decimal(row[2])) for row in cursor.fetchall()]


def money(x):
    """Вещественное значение с точностью до тысячных."""
    return f"{x:.3f}"


def print_table(rows):
    headers = ("Поставщик", "Декада месяца", "Затраты, ден. ед.")
    groups = []
    total = Decimal(0)
    for provider, entries in groupby(rows, key=lambda row: row[0]):
        group = []
        subtotal = Decimal(0)
        for _, decade, value in entries:
            group.append(("" if group else provider, DECADES[decade], money(value)))
            subtotal += value
        group.append(("", "Всего", money(subtotal)))
        groups.append(group)
        total += subtotal

    total_cells = ("Итого", "", money(total))
    widths = [max(len(cell) for cell in column)
              for column in zip(headers, total_cells, *(row for group in groups for row in group))]

    def rule(left, join, right):
        print(left + join.join("─" * (width + 2) for width in widths) + right)

    def row_line(cells):
        name, decade, value = cells
        print(f"│ {name:<{widths[0]}} │ {decade:<{widths[1]}} │ {value:>{widths[2]}} │")

    rule("┌", "┬", "┐")
    row_line(headers)
    if not groups:
        rule("└", "┴", "┘")
        print("нет продаж за указанный период")
        return
    rule("├", "┼", "┤")
    for index, group in enumerate(groups):
        if index:
            rule("├", "┼", "┤")
        for cells in group:
            row_line(cells)
    rule("└", "┴", "┘")
    width = sum(widths) + 10
    print(f"  Итого{money(total):>{width - len('  Итого') - 2}}")


def main(argv):
    for stream in (sys.stdout, sys.stderr):
        stream.reconfigure(encoding="utf-8")
    try:
        d1, d2, provider = parse_args(argv)
    except ValueError as err:
        print(err)
        return 1
    print("Сумма затрат клиентов (ден. ед.) по поставщику и декаде месяца")
    print(f"Период: {d1:%d.%m.%Y} - {d2:%d.%m.%Y}")
    print(f"Поставщик: {provider or 'все поставщики'}")
    print()
    try:
        rows = load(d1, d2, provider)
    except pyodbc.Error as err:
        print("ОШИБКА СУБД:", err)
        return 2
    print_table(rows)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
