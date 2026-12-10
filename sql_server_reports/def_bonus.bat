@echo off
setlocal
chcp 65001 >nul
set "CALC=%~dp0calculate1.sql"
set "START=01.01.2021"
set "END=30.06.2021"
if "%~1"=="boundary" (
    for %%P in (0 100) do for %%M in (0 1000) do (
        call "%~dp0s.bat" "%CALC%" %START% %END% %%P %%M || exit /b 1
        echo.
    )
    exit /b 0
)
if not "%~1"=="invalid" (
    echo ОШИБКА: укажите сценарий boundary или invalid.
    exit /b 1
)
set "LOG=%TEMP%\sales-sql_reports-%RANDOM%-%RANDOM%.tmp"
call :expect_error 50001 -1 0
set "RESULT=%errorlevel%"
if "%RESULT%"=="0" (
    call :expect_error 50002 10 -1
    if errorlevel 1 set "RESULT=1"
)
if exist "%LOG%" del "%LOG%"
exit /b %RESULT%

:expect_error
call "%~dp0s.bat" "%CALC%" %START% %END% %~2 %~3 > "%LOG%" 2>&1
set "SQL_RESULT=%errorlevel%"
type "%LOG%"
if "%SQL_RESULT%"=="0" (
    echo ОШИБКА: sqlcmd принял отрицательное значение.
    exit /b 1
)
findstr /r /c:"^[^0-9]* %~1," "%LOG%" >nul || exit /b 1
echo Получена ожидаемая ошибка %~1.
exit /b 0
