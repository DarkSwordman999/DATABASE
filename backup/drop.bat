@ECHO OFF
REM drop.bat - удаление базы BASE (по умолчанию base, другая - переменная BACKUP_BASE)
REM >psql -d postgres -c "DROP DATABASE BASE WITH (FORCE)"
REM WITH (FORCE) - закрыть открытые подключения к базе перед удалением
CALL "%~dp0config.bat"
IF /I "%BASE%"=="postgres" GOTO system
IF /I "%BASE%"=="template0" GOTO system
IF /I "%BASE%"=="template1" GOTO system
SET "PSQL="%PGBIN%\psql.exe" -q -X -d postgres"
ECHO ===== DROP DATABASE %BASE%
%PSQL% -c "DROP DATABASE IF EXISTS %BASE% WITH (FORCE)"
IF ERRORLEVEL 1 (ECHO ОШИБКА: база %BASE% не удалена & EXIT /B 1)
%PSQL% -c "SELECT datname FROM pg_database ORDER BY 1"
EXIT /B 0

:system
ECHO ОШИБКА: %BASE% - системная база, удалять нельзя
EXIT /B 1
