@echo off
setlocal
call "%~dp0def_config.bat" "%~1" || exit /b 1
set "PGCLIENTENCODING=UTF8"
echo \set table '%DEF_TABLE%' | "%PGBIN%\psql.exe" -X -v ON_ERROR_STOP=1 -At -f - -f "%~dp0def_z3_count_pg.sql" || exit /b 1
call "%~dp0..\s_TCP.bat" "%~dp0def_z3_count_ms.sql"
exit /b %errorlevel%
