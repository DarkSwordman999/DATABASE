@echo off
setlocal
call "%~dp0def_config.bat" "%~1" || exit /b 1
echo === Защита Миграция, этап 2: выгрузка %DEF_TABLE% из PostgreSQL ===
pushd "%DEF_WORK%" || exit /b 1
call :export_table
set "RESULT=%errorlevel%"
popd
exit /b %RESULT%

:export_table
set "PGCLIENTENCODING=WIN1251"
"%PGBIN%\pg_dump.exe" --schema-only --table="""%DEF_TABLE%""" "%PGDATABASE%" > "cr_%DEF_TABLE%.txt" || exit /b 1
call "%~dp0..\COPY\pg_dump_data.bat" "%DEF_TABLE%" || exit /b 1
(
    echo АКТ ВРЕМЕНИ
    echo Операция: выгрузка структуры и данных таблицы %DEF_TABLE%
    echo Дата: %DATE%
    echo Время: %TIME%
    echo Источник: PostgreSQL, база %PGDATABASE%
    echo Приёмник: MS SQL Server, база SALES
) > "act_%DEF_TABLE%.txt" || exit /b 1
type "act_%DEF_TABLE%.txt"
echo Структура: "%DEF_WORK%\cr_%DEF_TABLE%.txt"
echo Данные: "%DEF_WORK%\d_%DEF_TABLE%.txt"
exit /b 0
