@ECHO OFF
REM dump-n.bat <N> - выгрузка базы BASE в rar-архив ровно из N томов (для restore.bat N):
REM   N=1  - однотомный base_rar.rar (как dump-2.bat),
REM   N>=2 - многотомный base_rarM.part*.rar; размер тома подбирается по размеру сжатой копии:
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
IF NOT EXIST dumpn MKDIR dumpn
"%PGBIN%\pg_dump.exe" -E UTF8 %BASE% > dumpn\stdin
IF ERRORLEVEL 1 (RMDIR /S /Q dumpn & ECHO ОШИБКА: pg_dump базы %BASE% & EXIT /B 1)
REM размер сжатой копии S -> начальный размер тома S/N + запас на заголовки томов
IF EXIST dumpn\one.rar DEL dumpn\one.rar
"%RAR%" a -ep -inul dumpn\one.rar dumpn\stdin
FOR %%f IN (dumpn\one.rar) DO SET S=%%~zf
SET /A VOL=(S + N - 1) / N + 128
SET TRY=0

:try
SET /A TRY+=1
IF EXIST base_rarM.part*.rar DEL base_rarM.part*.rar
"%RAR%" a -si -inul -v%VOL%b base_rarM < dumpn\stdin
SET CNT=0
FOR %%f IN (base_rarM.part*.rar) DO SET /A CNT+=1
IF %CNT%==%N% GOTO done
IF %TRY% GEQ 50 GOTO fail
REM томов больше N - увеличить том, меньше - уменьшить
IF %CNT% GTR %N% (SET /A VOL+=32) ELSE (SET /A VOL-=32)
IF %VOL% LSS 64 GOTO fail
GOTO try

:done
RMDIR /S /Q dumpn
ECHO Копия базы %BASE% в %N%-томном архиве (том %VOL% байт):
FOR %%f IN (base_rarM.part*.rar) DO ECHO %%f: %%~zf байт
EXIT /B 0

:fail
RMDIR /S /Q dumpn
ECHO ОШИБКА: не удалось разбить копию (%S% байт в сжатом виде) ровно на %N% томов - получилось %CNT%
EXIT /B 1
