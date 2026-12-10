@ECHO OFF
REM s.bat <сценарий> [D1 D2 P|alpha M|G [N]] - сценарий Отчёты SQL Server в MS SQL Server (через migration\s.bat)
REM Пример: sql_server_reports\s.bat sql_server_reports\calculate1.sql 01.01.2021 30.06.2021 8.5 10.5 Андрей
IF /I "%~nx1"=="create_objects.sql" (
    CALL "%~dp0..\migration\def\def_snapshot.bat" backup sql_reports || EXIT /B 1
)
CALL "%~dp0..\migration\s.bat" %*
EXIT /B %ERRORLEVEL%
