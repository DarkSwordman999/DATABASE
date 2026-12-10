@ECHO OFF
REM run.bat [дата1 дата2 [категория]] - запуск программы ЛР8 варианта 20
REM Пример: lab8\v20\run.bat 01.07.2019 30.06.2023 мебель
CHCP 65001 >NUL
"%~dp0Lab08.exe" %*
EXIT /B %ERRORLEVEL%
