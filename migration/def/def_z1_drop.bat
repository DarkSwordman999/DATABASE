@echo off
setlocal
call "%~dp0def_config.bat" "%~1" || exit /b 1
call "%~dp0def_snapshot.bat" backup "%~1" || exit /b 1
echo === Защита Миграция, этап 1: удаление %DEF_TABLE% в MS SQL Server ===
call "%~dp0..\s_TCP.bat" "%~dp0def_z1_drop.sql"
exit /b %errorlevel%
