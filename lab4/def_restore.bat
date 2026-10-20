@ECHO OFF
REM def_restore.bat <20|22> [N] - защита ЛР4: удаление базы BASE (drop.bat) и восстановление её
REM из архива (restore.bat N):
REM   в.20 - из однотомного rar-архива base_rar.rar (создаёт dump-2.bat),
REM   в.22 - из многотомного rar-архива base_rarM.part*.rar (создают dump-3.bat, dump-n.bat N);
REM          N - число томов, по умолчанию - сколько томов в каталоге копий
REM затем прикладная задача варианта в восстановленной базе:
REM   в.20 - задача 1 (tasks\v20_task1.sql), в.22 - задача 2 (tasks\v22_task2.sql)
REM LR4_DEF_NOTASK=1 - задачу не решать (./h lr4 def и ./help lr4 def решают её сами,
REM с параметрами пользователя)
CALL "%~dp0config.bat"
SET "V=%~1"
SET "N=%~2"
SET "T="
IF "%V%"=="20" (SET "T=1" & SET "N=1")
IF "%V%"=="22" SET "T=2"
IF "%T%"=="" (ECHO ОШИБКА: укажите вариант 20 или 22 & EXIT /B 1)
SET "ROOT=%~dp0.."
REM архив проверяется до удаления базы, чтобы не остаться без базы и без копии
IF "%V%"=="20" IF NOT EXIST "%WORK%\base_rar.rar" (ECHO ОШИБКА: нет архива %WORK%\base_rar.rar - создайте копию: ./h lr4 dump2 & EXIT /B 1)
IF "%V%"=="20" GOTO run
SET C=0
FOR %%f IN ("%WORK%\base_rarM.part*.rar") DO SET /A C+=1
IF "%N%"=="" SET "N=%C%"
IF %C% LSS 2 (ECHO ОШИБКА: нет многотомного архива %WORK%\base_rarM.part*.rar - создайте копию: ./h lr4 dumpn 3 & EXIT /B 1)
IF NOT "%C%"=="%N%" (ECHO ОШИБКА: архив base_rarM состоит из %C% томов, а задано %N% - создайте архив: ./h lr4 dumpn %N% & EXIT /B 1)

:run
IF "%N%"=="1" (SET "KIND=однотомного") ELSE (SET "KIND=%N%-томного")
ECHO Защита ЛР4, вариант %V%: удаление базы %BASE% и восстановление из %KIND% rar-архива

ECHO ===== I. Удаление базы %BASE%
CALL "%~dp0drop.bat"
IF ERRORLEVEL 1 EXIT /B 1

ECHO ===== II. Восстановление базы %BASE% из архива
CALL "%~dp0restore.bat" %N%
IF ERRORLEVEL 1 EXIT /B 1

ECHO ===== III. Прикладная задача %T% варианта %V% в восстановленной базе %BASE%
IF "%LR4_DEF_NOTASK%"=="1" EXIT /B 0
"%PGBIN%\psql.exe" -q -X -P pager=off -d %BASE% -f "%ROOT%\tasks\v%V%_task%T%.sql"
