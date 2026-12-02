@echo off
echo ############################################################
echo #  ЗАЩИТА ЛР6, ВАРИАНТ 20                                  #
echo #  1) удалить КАТЕГОРИЯ в MS SQL                           #
echo #  2) структура + данные + акт времени из PostgreSQL       #
echo #  3) создать КАТЕГОРИЯ в MS SQL, залить данные, вывести   #
echo ############################################################
echo.
call "%~dp0def_z1_drop.bat"   || exit /b 1
echo.
call "%~dp0def_z2_dump.bat"   || exit /b 1
echo.
call "%~dp0def_z3_create.bat" || exit /b 1
echo.
echo === ЗАЩИТА ЛР6, ВАРИАНТ 20: ВЫПОЛНЕНО ===
exit /b 0