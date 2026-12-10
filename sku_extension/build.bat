@ECHO OFF
SETLOCAL
IF "%~1"=="" (
    ECHO Usage: build.bat "PostgreSQL installation directory" "output directory"
    EXIT /B 2
)
IF "%~2"=="" EXIT /B 2
WHERE cl >NUL 2>NUL || EXIT /B 1
IF NOT EXIST "%~2" MKDIR "%~2" || EXIT /B 1
PUSHD "%~2" || EXIT /B 1
cl /nologo /LD /TC /O2 /W3 /wd5105 /D_WIN64 /DWIN32 ^
    /I"%~1\include" /I"%~1\include\server" ^
    /I"%~1\include\server\port\win32_msvc" /I"%~1\include\server\port\win32" ^
    "%~dp0sales_sku.c" /link /OUT:sales_sku.dll "%~1\lib\postgres.lib"
SET "BUILD_EXIT=%ERRORLEVEL%"
POPD
EXIT /B %BUILD_EXIT%
