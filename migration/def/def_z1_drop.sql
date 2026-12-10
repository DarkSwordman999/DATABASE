USE [SALES];
GO
DROP TABLE IF EXISTS dbo.[$(DEF_TABLE)];
SELECT name AS [таблица] FROM sys.tables ORDER BY name;
GO
