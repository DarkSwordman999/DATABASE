@ECHO OFF
REM arc-n.bat <N> - подготовить в каталоге WORK rar-архив копии базы ровно из N томов
REM (для restore.bat N): N=1 - base_rar.rar, N>=2 - base_rarM.part*.rar.
REM Если такой архив уже есть - ничего не делать. Иначе извлечь копию (файл stdin)
REM из имеющегося архива - base_rarM.part*.rar с любым числом томов или base_rar.rar -
REM и перепаковать её в N томов (split-n.bat). База для этого не нужна.
SETLOCAL
CALL "%~dp0config.bat"
SET "N=%~1"
CD /D "%WORK%"
SET C=0
FOR %%f IN (base_rarM.part*.rar) DO SET /A C+=1
IF %N%==1 IF EXIST base_rar.rar EXIT /B 0
IF NOT %N%==1 IF %C%==%N% EXIT /B 0

REM источник копии: первый том многотомного архива (part1, part01, ...), иначе однотомный
SET "SRC="
SET "K=%C%"
FOR %%p IN (1 01 001 0001) DO IF NOT DEFINED SRC IF EXIST base_rarM.part%%p.rar SET "SRC=base_rarM.part%%p.rar"
IF NOT DEFINED SRC IF EXIST base_rar.rar (SET "SRC=base_rar.rar" & SET "K=1")
IF NOT DEFINED SRC (ECHO ОШИБКА: в каталоге %WORK% нет архива копии base_rar.rar или base_rarM.part*.rar - создайте его: ./help backup dumpn %N% & EXIT /B 1)

ECHO Архива из %N% томов нет - копия из %SRC% [томов %K%] перепаковывается в %N% томов
IF EXIST arcn RMDIR /S /Q arcn
MKDIR arcn
"%RAR%" e -o+ -inul %SRC% arcn\
IF NOT EXIST arcn\stdin (RMDIR /S /Q arcn & ECHO ОШИБКА: файл stdin не извлечён из %SRC% & EXIT /B 1)
CALL "%~dp0split-n.bat" %N% arcn\stdin
SET R=%ERRORLEVEL%
RMDIR /S /Q arcn
EXIT /B %R%
