@echo off
call "%~dp0def_config.bat"
echo === ЗАЩИТА ЛР6, п.3: создание таблицы %DEF_TABLE% в MS SQL и загрузка данных ===

rem --- структура: pg_dump -s -> sel2 -> T-SQL CREATE TABLE ---
echo >>> Файл: lab6\COPY\sel2.exe (фильтр структуры)
if not exist "%~dp0..\COPY\sel2.exe" (
    echo ОШИБКА: нет sel2.exe, соберите make_sel2.bat & exit /b 1
)
"%~dp0..\COPY\sel2.exe" < "%DEF_WORK%\cr_%DEF_TABLE%.txt" > "%DEF_WORK%\create_%DEF_TABLE%.sql"
if errorlevel 1 (
    echo ОШИБКА: sel2.exe не смог обработать структуру & exit /b 1
)
echo Сценарий CREATE TABLE: %DEF_WORK%\create_%DEF_TABLE%.sql
type "%DEF_WORK%\create_%DEF_TABLE%.sql"

rem --- выполнить CREATE TABLE в MS SQL ---
echo.
echo >>> Файл: %DEF_WORK%\create_%DEF_TABLE%.sql
call "%~dp0..\s_TCP.bat" "%DEF_WORK%\create_%DEF_TABLE%.sql" 1251
if errorlevel 1 exit /b 1

rem --- загрузка данных: BULK INSERT с CODEPAGE='1251' ---
set "table=%DEF_TABLE%"
set "copydir=%~dp0work"
echo.
echo >>> Файл: lab6\COPY\BULK_ (шаблон BULK INSERT)
call "%~dp0..\s_TCP.bat" "%~dp0..\COPY\BULK_" 1251
if errorlevel 1 exit /b 1

rem --- вывод содержимого ---
echo.
echo === Содержимое таблицы %DEF_TABLE% в MS SQL Server ===
call "%~dp0..\s_TCP.bat" "%~dp0def_z3_select.sql" 1251
if errorlevel 1 exit /b 1

rem --- сверка числа строк PG и MS SQL ---
echo.
echo === Сверка числа строк: PostgreSQL (sales) и MS SQL (SALES) ===
call "%~dp0def_z3_count.bat"
exit /b 0