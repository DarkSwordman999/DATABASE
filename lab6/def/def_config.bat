@echo off
rem def_config.bat - настройки защиты ЛР6, вариант 20
rem Таблица-справочник варианта 20 (*) = КАТЕГОРИЯ
set "DEF_TABLE=КАТЕГОРИЯ"
set "DEF_DB=SALES"
set "DEF_WORK=%~dp0work"
if not exist "%DEF_WORK%" mkdir "%DEF_WORK%"
exit /b 0