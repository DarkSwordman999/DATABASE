@echo off
setlocal
call "%~dp0def_config.bat" "%~1" || exit /b 1
if not exist "%~dp0..\COPY\sel2.exe" (
    echo ОШИБКА: сначала соберите фильтр командой .\help migration sel2.
    exit /b 1
)
call "%~dp0def_z1_drop.bat" "%~1" || exit /b 1
call "%~dp0def_z2_dump.bat" "%~1" || exit /b 1
call "%~dp0def_z3_create.bat" "%~1"
exit /b %errorlevel%
