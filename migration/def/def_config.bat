@echo off
chcp 65001 >nul
set "DEF_TABLE=КАТЕГОРИЯ"
if "%~1"=="customers" set "DEF_TABLE=КЛИЕНТ"
if not "%~1"=="" if not "%~1"=="categories" if not "%~1"=="customers" (
    echo ОШИБКА: укажите сценарий categories или customers.
    exit /b 1
)
set "DEF_WORK=%~dp0work"
if not exist "%DEF_WORK%" mkdir "%DEF_WORK%" || exit /b 1
call "%~dp0..\config.bat"
