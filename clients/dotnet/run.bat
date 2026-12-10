@ECHO OFF
REM run.bat [дата1 дата2 [категория]] - запуск программы Приложения сценария dotnet
REM Пример: clients\dotnet\run.bat 01.07.2019 30.06.2023 мебель
CHCP 65001 >NUL
"%~dp0SalesReport.exe" %*
EXIT /B %ERRORLEVEL%
