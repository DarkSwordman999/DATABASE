@echo off
setlocal
call "%~dp0def_config.bat" "%~1" || exit /b 1
echo === Защита Миграция, этап 3: создание и загрузка %DEF_TABLE% в MS SQL Server ===
set "FILTER=%~dp0..\COPY\sel2.exe"
if not exist "%FILTER%" (
    echo ОШИБКА: сначала соберите фильтр командой .\help migration sel2.
    exit /b 1
)
set "DDL=%DEF_WORK%\create_%DEF_TABLE%.sql"
if not exist "%DEF_WORK%\cr_%DEF_TABLE%.txt" exit /b 1
if not exist "%DEF_WORK%\d_%DEF_TABLE%.txt" exit /b 1
"%FILTER%" < "%DEF_WORK%\cr_%DEF_TABLE%.txt" > "%DDL%" || exit /b 1
call "%~dp0..\s_TCP.bat" "%DDL%" 1251 || exit /b 1
call "%~dp0..\s_TCP.bat" "%~dp0def_z3_select.sql" || exit /b 1
call "%~dp0def_z3_count.bat" "%~1"
exit /b %errorlevel%
