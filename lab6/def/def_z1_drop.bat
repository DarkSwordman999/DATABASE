@echo off
call "%~dp0def_config.bat"
echo === ЗАЩИТА ЛР6, п.1: удаление таблицы %DEF_TABLE% в MS SQL Server ===
echo >>> Файл: lab6\def\def_z1_drop.sql
call "%~dp0..\s_TCP.bat" "%~dp0def_z1_drop.sql" 1251
if errorlevel 1 exit /b 1
echo.
echo Проверка: таблица %DEF_TABLE% должна отсутствовать.
call "%~dp0..\COPY\disp.bat"
exit /b 0