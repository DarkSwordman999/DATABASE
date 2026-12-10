@echo off
setlocal
set "VARIANT=%~2"
if not defined VARIANT set "VARIANT=categories"
set "CONFIG_VARIANT=%VARIANT%"
if "%VARIANT%"=="sql_reports" set "CONFIG_VARIANT=categories"
call "%~dp0def_config.bat" "%CONFIG_VARIANT%" || exit /b 1
set "SNAPSHOT=%DEF_WORK%\before_%VARIANT%.bak"
set "DEF_BACKUP=%SNAPSHOT:'=''%"
if "%~1"=="backup" (
    echo Резервная копия SALES: "%SNAPSHOT%"
    call "%~dp0..\s_TCP.bat" "%~dp0def_backup.sql"
    exit /b
)
if not "%~1"=="rollback" exit /b 1
echo Восстановление SALES из "%SNAPSHOT%"
call "%~dp0..\s_TCP.bat" "%~dp0def_rollback.sql"
exit /b %errorlevel%
