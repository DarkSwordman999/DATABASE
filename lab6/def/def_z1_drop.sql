-- Защита ЛР6, вариант 20, п.1: удалить таблицу КАТЕГОРИЯ в MS SQL Server
USE SALES;
GO
IF OBJECT_ID(N'dbo.КАТЕГОРИЯ', N'U') IS NOT NULL
BEGIN
    DROP TABLE dbo.КАТЕГОРИЯ;
    PRINT N'Таблица КАТЕГОРИЯ удалена.';
END
ELSE
    PRINT N'Таблица КАТЕГОРИЯ уже отсутствует.';
GO
-- контроль: список таблиц базы SALES
SELECT name AS [таблица]
FROM sys.tables
ORDER BY name;
GO