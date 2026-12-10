@ECHO OFF
REM dump-n.bat <N> - выгрузка базы BASE в rar-архив ровно из N томов (для restore.bat N):
REM   N=1  - однотомный base_rar.rar (как dump-2.bat),
REM   N>=2 - многотомный base_rarM.part*.rar; размер тома подбирает split-n.bat:
REM >pg_dump.exe BASE | rar a -si -v<размер>b base_rarM
CALL "%~dp0config.bat"
SET "N=%~1"
IF "%N%"=="" (ECHO ОШИБКА: укажите число томов N - целое больше 0 & EXIT /B 1)
SET "NN="
FOR /F "delims=0123456789" %%c IN ("%N%.") DO SET "NN=%%c"
IF NOT "%NN%"=="." (ECHO ОШИБКА: укажите число томов N - целое больше 0 & EXIT /B 1)
IF %N% LSS 1 (ECHO ОШИБКА: укажите число томов N - целое больше 0 & EXIT /B 1)
IF %N%==1 (CALL "%~dp0dump-2.bat" & EXIT /B)
CD /D "%WORK%"

REM копия во временный файл (имя stdin - как при выгрузке через конвейер с ключом -si)
IF EXIST dumpn RMDIR /S /Q dumpn
MKDIR dumpn
"%PGBIN%\pg_dump.exe" -E UTF8 %BASE% > dumpn\stdin
IF ERRORLEVEL 1 (RMDIR /S /Q dumpn & ECHO ОШИБКА: pg_dump базы %BASE% & EXIT /B 1)
CALL "%~dp0split-n.bat" %N% dumpn\stdin
SET R=%ERRORLEVEL%
RMDIR /S /Q dumpn
EXIT /B %R%
