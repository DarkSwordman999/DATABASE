// =====================================================================
// Приложения, сценарий dotnet (C#): распределение количества проданных товаров (шт)
// по категории товара (Признак 1) и кварталу (Признак 2)
// за период [01.07.2019, 30.06.2023] по данным базы SALES в MS SQL Server.
//
// Запуск:  SalesReport.exe [дата1 дата2 [категория]]      (даты - ДД.ММ.ГГГГ)
//   SalesReport.exe                                  - период по умолчанию, все категории
//   SalesReport.exe 01.01.2021 31.12.2021            - заданный период, все категории
//   SalesReport.exe 01.07.2019 30.06.2023 мебель     - только категория «мебель»
// Сервер задаётся переменной окружения CLIENTS_SERVER
// (по умолчанию (localdb)\MSSQLLocalDB, Windows-аутентификация).
// =====================================================================
using System;
using System.Collections.Generic;
using System.Data;
using System.Data.SqlClient;
using System.Globalization;
using System.Text;

class SalesReport
{
    const string DefaultServer = @"(localdb)\MSSQLLocalDB";
    static readonly string[] Quarters = { "1-й", "2-й", "3-й", "4-й" };

    // Запрос: Признак 1 - наименование категории, Признак 2 - номер квартала,
    // Величина - сумма количества. Параметры @d1, @d2 - границы периода,
    // @cat - категория (NULL - все категории).
    const string Query =
        "SELECT КАТЕГОРИЯ.наименование, DATEPART(QUARTER, ПРОДАЖА.дата), SUM(ПРОДАЖА.количество) " +
        "FROM ПРОДАЖА " +
        "  INNER JOIN ТОВАР     ON ТОВАР.код = ПРОДАЖА.товар " +
        "  INNER JOIN КАТЕГОРИЯ ON КАТЕГОРИЯ.код = ТОВАР.категория " +
        "WHERE CAST(ПРОДАЖА.дата AS date) BETWEEN @d1 AND @d2 " +
        "  AND (@cat IS NULL OR КАТЕГОРИЯ.наименование = @cat) " +
        "GROUP BY КАТЕГОРИЯ.наименование, DATEPART(QUARTER, ПРОДАЖА.дата) " +
        "ORDER BY КАТЕГОРИЯ.наименование, DATEPART(QUARTER, ПРОДАЖА.дата)";

    static int Main(string[] args)
    {
        Console.OutputEncoding = new UTF8Encoding(false);

        DateTime d1 = new DateTime(2019, 7, 1), d2 = new DateTime(2023, 6, 30);
        string category = null;
        if (args.Length == 1 || args.Length > 3)
        {
            Console.WriteLine("Использование: SalesReport.exe [дата1 дата2 [категория]]");
            return 1;
        }
        if (args.Length >= 2 && !(ParseDate(args[0], out d1) && ParseDate(args[1], out d2)))
        {
            Console.WriteLine("ОШИБКА: даты задаются в формате ДД.ММ.ГГГГ");
            return 1;
        }
        if (args.Length == 3 && args[2].Trim() != "")
            category = args[2].Trim();

        string server = Environment.GetEnvironmentVariable("CLIENTS_SERVER") ?? DefaultServer;
        string connectionString =
            "Server=" + server + ";Initial Catalog=SALES;Integrated Security=True;Persist Security Info=False";

        Console.WriteLine("Количество проданных товаров (шт) по категории товара и кварталу");
        Console.WriteLine("Период: {0:dd.MM.yyyy} - {1:dd.MM.yyyy}", d1, d2);
        Console.WriteLine("Категория товара: {0}", category ?? "все категории");
        Console.WriteLine();

        try
        {
            List<object[]> rows = Load(connectionString, d1, d2, category);
            Print(rows, category == null);
        }
        catch (SqlException ex)
        {
            Console.WriteLine("ОШИБКА СУБД: " + ex.Message);
            return 2;
        }
        return 0;
    }

    static bool ParseDate(string s, out DateTime d)
    {
        return DateTime.TryParseExact(s, "dd.MM.yyyy", CultureInfo.InvariantCulture,
                                      DateTimeStyles.None, out d);
    }

    // Выполнение параметризованного запроса (SqlConnection, SqlCommand, SqlDataReader)
    static List<object[]> Load(string connectionString, DateTime d1, DateTime d2, string category)
    {
        var rows = new List<object[]>();
        using (var connection = new SqlConnection(connectionString))
        using (var command = new SqlCommand(Query, connection))
        {
            command.Parameters.AddWithValue("@d1", d1.Date);
            command.Parameters.AddWithValue("@d2", d2.Date);
            command.Parameters.Add("@cat", SqlDbType.NVarChar).Value = (object)category ?? DBNull.Value;
            connection.Open();
            using (SqlDataReader reader = command.ExecuteReader())
            {
                while (reader.Read())
                    rows.Add(new object[] { reader.GetString(0), reader.GetInt32(1), Convert.ToInt64(reader[2]) });
            }
        }
        return rows;
    }

    static void Print(List<object[]> rows, bool showCategory)
    {
        string format = showCategory ? "│ {0,-20} │ {1,-8} │ {2,14} │" : "│ {1,-8} │ {2,14} │";
        string heading = string.Format(format, "Категория товара", "Квартал", "Продано, шт");
        Console.WriteLine(Rule(showCategory, '┌', '┬', '┐'));
        Console.WriteLine(heading);
        if (rows.Count == 0)
        {
            Console.WriteLine(Rule(showCategory, '└', '┴', '┘'));
            Console.WriteLine("нет продаж за указанный период");
            return;
        }
        Console.WriteLine(Rule(showCategory, '├', '┼', '┤'));

        string current = null;
        long subtotal = 0, total = 0;
        foreach (object[] row in rows)
        {
            string category = (string)row[0];
            if (current != null && category != current)
            {
                Console.WriteLine(format, "", "Всего", subtotal);
                Console.WriteLine(Rule(showCategory, '├', '┼', '┤'));
                subtotal = 0;
            }
            Console.WriteLine(format, category == current ? "" : category,
                              Quarters[(int)row[1] - 1], row[2]);
            current = category;
            subtotal += (long)row[2];
            total += (long)row[2];
        }
        Console.WriteLine(format, "", "Всего", subtotal);
        Console.WriteLine(Rule(showCategory, '└', '┴', '┘'));
        Console.WriteLine("  Итого" + total.ToString().PadLeft(heading.Length - "  Итого".Length - 2));
    }

    static string Rule(bool showCategory, char left, char joint, char right)
    {
        string category = showCategory ? new string('─', 22) + joint : "";
        return left + category + new string('─', 10) + joint + new string('─', 16) + right;
    }
}
