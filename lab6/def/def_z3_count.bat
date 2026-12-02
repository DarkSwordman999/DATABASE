@echo off
call "%~dp0def_config.bat"
echo --- PostgreSQL ---
call "%~dp0..\..\s.bat" "%~dp0def_z3_count_pg.sql"
echo --- MS SQL Server ---
call "%~dp0..\s_TCP.bat" "%~dp0def_z3_count_ms.sql" 1251
exit /b 0