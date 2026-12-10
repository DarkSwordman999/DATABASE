@ECHO OFF
REM split-n.bat <N> <файл> - упаковка файла копии базы в rar-архив каталога WORK ровно из N томов
REM (в архиве файл получает имя stdin, как при pg_dump | rar a -si):
REM   N=1  - однотомный base_rar.rar,
REM   N>=2 - многотомный base_rarM.part*.rar; размер тома подбирается двоичным поиском.
REM rar не делает тома меньше 1000 байт: если сжатая копия не делится на N таких томов,
REM она упаковывается без сжатия (ключ -m0) - так томов можно получить больше.
REM >rar a -si -v<размер>b base_rarM < файл
REM Новый архив собирается во временном каталоге и заменяет старый только при успехе.
SETLOCAL
CALL "%~dp0config.bat"
SET "N=%~1"
SET "SRC=%~f2"
IF "%N%"=="" (ECHO ОШИБКА: укажите число томов N - целое больше 0 & EXIT /B 1)
SET "NN="
FOR /F "delims=0123456789" %%c IN ("%N%.") DO SET "NN=%%c"
IF NOT "%NN%"=="." (ECHO ОШИБКА: укажите число томов N - целое больше 0 & EXIT /B 1)
IF %N% LSS 1 (ECHO ОШИБКА: укажите число томов N - целое больше 0 & EXIT /B 1)
IF NOT EXIST "%SRC%" (ECHO ОШИБКА: нет файла копии %SRC% & EXIT /B 1)
CD /D "%WORK%"
SET "TMPD=%WORK%\splitn"
IF EXIST "%TMPD%" RMDIR /S /Q "%TMPD%"
MKDIR "%TMPD%"
IF %N%==1 GOTO one

REM CNT при наименьшем томе - наибольшее возможное число томов
SET "M="
SET LO=1000
CALL :pack %LO%
IF %CNT% LSS %N% (SET "M=-m0" & CALL :pack %LO%)
IF %CNT% LSS %N% GOTO toomany
FOR %%f IN ("%SRC%") DO SET /A HI=%%~zf+4096

:search
IF %LO% GTR %HI% GOTO fail
SET /A MID=(LO+HI)/2
CALL :pack %MID%
IF %CNT%==%N% GOTO done
REM томов больше N - увеличить том, меньше - уменьшить
IF %CNT% GTR %N% (SET /A LO=MID+1) ELSE (SET /A HI=MID-1)
GOTO search

:done
IF EXIST base_rarM.part*.rar DEL base_rarM.part*.rar
MOVE /Y "%TMPD%\base_rarM.part*.rar" . >NUL
RMDIR /S /Q "%TMPD%"
IF "%M%"=="-m0" ECHO Копия упакована без сжатия: сжатая не делится на %N% томов по 1000 байт и больше
ECHO Копия базы в %N%-томном архиве, том %MID% байт:
IF EXIST base_rarM.part1.rar (
    FOR /L %%i IN (1,1,%N%) DO FOR %%f IN (base_rarM.part%%i.rar) DO ECHO %%f: %%~zf байт
) ELSE (
    FOR %%f IN (base_rarM.part*.rar) DO ECHO %%f: %%~zf байт
)
EXIT /B 0

:one
"%RAR%" a -si -inul "%TMPD%\base_rar" < "%SRC%"
IF NOT EXIST "%TMPD%\base_rar.rar" (RMDIR /S /Q "%TMPD%" & ECHO ОШИБКА: архив base_rar.rar не создан & EXIT /B 1)
MOVE /Y "%TMPD%\base_rar.rar" . >NUL
RMDIR /S /Q "%TMPD%"
FOR %%f IN (base_rar.rar) DO ECHO base_rar.rar: %%~zf байт
EXIT /B 0

:toomany
RMDIR /S /Q "%TMPD%"
FOR %%f IN ("%SRC%") DO ECHO ОШИБКА: копию базы - %%~zf байт - нельзя разбить на %N% томов:
ECHO rar не делает тома меньше 1000 байт, наибольшее число томов для этой копии - %CNT%
EXIT /B 1

:fail
RMDIR /S /Q "%TMPD%"
ECHO ОШИБКА: не удалось подобрать размер тома, при котором томов ровно %N%
EXIT /B 1

REM :pack <размер тома> - упаковать копию во временный каталог, CNT - число томов
:pack
DEL /Q "%TMPD%\*" 2>NUL
"%RAR%" a -si -inul %M% -v%1b "%TMPD%\base_rarM" < "%SRC%"
SET CNT=0
FOR %%f IN ("%TMPD%\base_rarM.part*.rar") DO SET /A CNT+=1
REM копия уместилась в один том - rar называет его base_rarM.rar, без номера части
IF %CNT%==0 IF EXIST "%TMPD%\base_rarM.rar" SET CNT=1
EXIT /B 0
