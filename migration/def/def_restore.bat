@echo off
call "%~dp0def_config.bat"
echo === Возврат исходного состояния: перекопировать все таблицы PG -> MS SQL ===
echo >>> Файл: migration\COPY\copy_to_MS_SQL.bat
call "%~dp0..\COPY\copy_to_MS_SQL.bat"
if errorlevel 1 exit /b 1
echo.
call "%~dp0..\COPY\disp.bat"
exit /b 0