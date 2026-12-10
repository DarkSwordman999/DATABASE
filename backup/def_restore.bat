@ECHO OFF
REM def_restore.bat <single|multipart> [N] - защита Резервное копирование: удаление базы BASE (drop.bat) и восстановление её
REM из архива (restore.bat N):
REM   single - из однотомного rar-архива base_rar.rar (создаёт dump-2.bat),
REM   multipart - из многотомного rar-архива base_rarM.part*.rar (создают dump-3.bat, dump-n.bat N);
REM          N - любое число томов от 2, по умолчанию - сколько томов в каталоге копий;
REM          если архива из N томов нет, копия перепаковывается в N томов (arc-n.bat)
REM затем прикладная задача сценария в восстановленной базе:
REM   single - задача 1 (tasks\goods_task1.sql), multipart - задача 2 (tasks\customers_task2.sql)
REM BACKUP_DEF_NOTASK=1 - задачу не решать (./h backup def и ./help backup def решают её сами,
REM с параметрами пользователя)
CALL "%~dp0config.bat"
SET "V=%~1"
SET "N=%~2"
SET "T="
IF "%V%"=="single" (SET "T=1" & SET "N=1" & SET "TASK_SET=goods")
IF "%V%"=="multipart" (SET "T=2" & SET "TASK_SET=customers")
IF "%T%"=="" (ECHO ОШИБКА: укажите сценарий single или multipart & EXIT /B 1)
SET "ROOT=%~dp0.."
REM архив проверяется до удаления базы, чтобы не остаться без базы и без копии
IF "%V%"=="single" IF NOT EXIST "%WORK%\base_rar.rar" (ECHO ОШИБКА: нет архива %WORK%\base_rar.rar - создайте копию: ./h backup dump2 & EXIT /B 1)
IF "%V%"=="single" GOTO run
SET C=0
FOR %%f IN ("%WORK%\base_rarM.part*.rar") DO SET /A C+=1
IF "%N%"=="" IF %C% GEQ 2 SET "N=%C%"
IF "%N%"=="" SET N=3
SET "NN="
FOR /F "delims=0123456789" %%c IN ("%N%.") DO SET "NN=%%c"
IF NOT "%NN%"=="." (ECHO ОШИБКА: число томов N - целое от 2 & EXIT /B 1)
IF %N% LSS 2 (ECHO ОШИБКА: число томов N - целое от 2 & EXIT /B 1)
CALL "%~dp0arc-n.bat" %N%
IF ERRORLEVEL 1 EXIT /B 1

:run
IF "%N%"=="1" (SET "KIND=однотомного") ELSE (SET "KIND=%N%-томного")
ECHO Защита Резервное копирование, сценарий %V%: удаление базы %BASE% и восстановление из %KIND% rar-архива

ECHO ===== I. Удаление базы %BASE%
CALL "%~dp0drop.bat"
IF ERRORLEVEL 1 EXIT /B 1

ECHO ===== II. Восстановление базы %BASE% из архива
CALL "%~dp0restore.bat" %N%
IF ERRORLEVEL 1 EXIT /B 1

ECHO ===== III. Прикладная задача %T% сценария %V% в восстановленной базе %BASE%
IF "%BACKUP_DEF_NOTASK%"=="1" EXIT /B 0
"%PGBIN%\psql.exe" -q -X -P pager=off -d %BASE% -f "%ROOT%\tasks\%TASK_SET%_task%T%.sql"
