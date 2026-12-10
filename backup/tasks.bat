@ECHO OFF
REM tasks.bat <N> [база] - контрольные прикладные задачи сценария в базе (по умолчанию BASE)
REM с выводом результатов в файлы taskN-01, taskN-02, taskN-03 (каталог backup\work)
REM Сценарий - переменная BACKUP_VARIANT (single или multipart, задаётся в run_all.bat; по умолчанию single):
REM   01 - задание 1 сценария из исходного набора SALES (tasks\{goods,customers}_task1.sql)
REM   02 - задание 2 сценария из исходного набора SALES (tasks\{goods,customers}_task2.sql)
REM   03 - контроль количества строк во всех таблицах (helper\counts.sql)
CALL "%~dp0config.bat"
SET "DB=%~2"
IF "%DB%"=="" SET "DB=%BASE%"
IF "%BACKUP_VARIANT%"=="" SET BACKUP_VARIANT=single
SET "TASK_SET=goods"
IF "%BACKUP_VARIANT%"=="multipart" SET "TASK_SET=customers"
SET "ROOT=%~dp0.."
CD /D "%WORK%"
"%PGBIN%\psql.exe" -q -X -P footer=off -P pager=off -d %DB% -f "%ROOT%\tasks\%TASK_SET%_task1.sql" > task%~1-01
"%PGBIN%\psql.exe" -q -X -P footer=off -P pager=off -d %DB% -f "%ROOT%\tasks\%TASK_SET%_task2.sql" > task%~1-02
"%PGBIN%\psql.exe" -q -X -P footer=off -P pager=off -d %DB% -f "%ROOT%\helper\counts.sql" > task%~1-03
ECHO Задачи сценария %BACKUP_VARIANT% решены в базе %DB%: task%~1-01, task%~1-02, task%~1-03
