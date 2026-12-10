@ECHO OFF
REM restore.bat <N> - восстановление базы BASE из N-томного rar-архива (каталог WORK):
REM   N=1  - однотомный архив base_rar.rar (создаёт dump-2.bat),
REM   N>=2 - многотомный архив base_rarM.part*.rar из N томов (dump-n.bat N или dump-3.bat);
REM N - любое: если архива из N томов нет, копия из имеющегося архива перепаковывается
REM в N томов (arc-n.bat)
REM >rar e base_rar.rar   (или первый том base_rarM.part1.rar - rar сам читает следующие тома)
REM >psql -d postgres -c "CREATE DATABASE BASE"
REM >psql BASE < stdin
REM База BASE не должна существовать - сначала удалить её: drop.bat
CALL "%~dp0config.bat"
SET "N=%~1"
IF "%N%"=="" (ECHO ОШИБКА: укажите число томов N - целое больше 0 & EXIT /B 1)
SET "NN="
FOR /F "delims=0123456789" %%c IN ("%N%.") DO SET "NN=%%c"
IF NOT "%NN%"=="." (ECHO ОШИБКА: укажите число томов N - целое больше 0 & EXIT /B 1)
IF %N% LSS 1 (ECHO ОШИБКА: укажите число томов N - целое больше 0 & EXIT /B 1)
SET "ROOT=%~dp0.."
SET "PSQL="%PGBIN%\psql.exe" -q -X -d postgres"
CD /D "%WORK%"

CALL "%~dp0arc-n.bat" %N%
IF ERRORLEVEL 1 EXIT /B 1
REM первый том: при 10 и более томах rar нумерует их part01, part02, ...
SET "MASK=base_rar.rar"
SET "ARC=base_rar.rar"
IF NOT %N%==1 SET "MASK=base_rarM.part*.rar"
IF NOT %N%==1 SET "ARC="
IF NOT %N%==1 FOR %%p IN (1 01 001 0001) DO IF NOT DEFINED ARC IF EXIST base_rarM.part%%p.rar SET "ARC=base_rarM.part%%p.rar"
IF %N%==1 (SET "KIND=однотомного") ELSE (SET "KIND=%N%-томного")
ECHO Восстановление базы %BASE% из %KIND% rar-архива

ECHO ===== 1. Архив копии базы %BASE% (каталог %WORK%): томов %N%
REM тома по порядку номеров (part1, part2, ..., part10), а не по алфавиту
IF "%ARC%"=="base_rarM.part1.rar" (
    FOR /L %%i IN (1,1,%N%) DO FOR %%f IN (base_rarM.part%%i.rar) DO ECHO %%f  %%~zf байт  %%~tf
) ELSE (
    FOR %%f IN (%MASK%) DO ECHO %%f  %%~zf байт  %%~tf
)

ECHO ===== 2. Извлечение %ARC% в текстовый файл stdin
IF EXIST stdin DEL stdin
"%RAR%" e -o+ -inul %ARC%
IF NOT EXIST stdin (ECHO ОШИБКА: файл stdin не извлечён из %ARC% & EXIT /B 1)
FOR %%f IN (stdin) DO ECHO stdin: %%~zf байт

ECHO ===== 3. CREATE DATABASE %BASE%, psql %BASE% ^< stdin
%PSQL% -c "CREATE DATABASE %BASE%"
IF ERRORLEVEL 1 (ECHO ОШИБКА: база %BASE% не создана - если она есть, удалите её: ./help backup drop & EXIT /B 1)
"%PGBIN%\psql.exe" -q -X -d %BASE% < stdin >NUL
%PSQL% -c "SELECT datname FROM pg_database ORDER BY 1"
"%PGBIN%\psql.exe" -q -X -P pager=off -d %BASE% -f "%ROOT%\helper\counts.sql"
EXIT /B 0
