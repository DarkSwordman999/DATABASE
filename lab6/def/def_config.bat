@echo off
chcp 65001 >nul
set "DEF_TABLE=КАТЕГОРИЯ"
if "%~1"=="22" set "DEF_TABLE=КЛИЕНТ"
if not "%~1"=="" if not "%~1"=="20" if not "%~1"=="22" (
    echo ОШИБКА: укажите сценарий 20 или 22.
    exit /b 1
)
set "DEF_WORK=%~dp0work"
if not exist "%DEF_WORK%" mkdir "%DEF_WORK%" || exit /b 1
call "%~dp0..\config.bat"
