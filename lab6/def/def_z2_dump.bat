@echo off
call "%~dp0def_config.bat"
echo === ЗАЩИТА ЛР6, п.2: получение структуры и данных таблицы %DEF_TABLE% из PostgreSQL ===

rem --- акт времени: фиксируем момент операции ---
for /f "tokens=1-6 delims=/:, " %%a in ("%DATE% %TIME%") do (
    set "D=%%a-%%b-%%c" & set "T=%%d:%%e:%%f"
)
> "%DEF_WORK%\act_%DEF_TABLE%.txt" echo АКТ ВРЕМЕНИ
>>"%DEF_WORK%\act_%DEF_TABLE%.txt" echo Операция: получение структуры и данных таблицы %DEF_TABLE% из PostgreSQL
>>"%DEF_WORK%\act_%DEF_TABLE%.txt" echo Дата: %DATE%
>>"%DEF_WORK%\act_%DEF_TABLE%.txt" echo Время: %TIME%
>>"%DEF_WORK%\act_%DEF_TABLE%.txt" echo Источник: PostgreSQL, база sales
>>"%DEF_WORK%\act_%DEF_TABLE%.txt" echo Приёмник: MS SQL Server, база %DEF_DB%
type "%DEF_WORK%\act_%DEF_TABLE%.txt"
echo.

rem --- структура таблицы (pg_dump -s) ---
echo >>> Файл: lab6\COPY\pg_dump_str.bat %DEF_TABLE%
call "%~dp0..\COPY\pg_dump_str.bat" "%DEF_TABLE%"
if errorlevel 1 exit /b 1
if exist "%~dp0..\COPY\cr_%DEF_TABLE%.txt" (
    copy /y "%~dp0..\COPY\cr_%DEF_TABLE%.txt" "%DEF_WORK%\cr_%DEF_TABLE%.txt" >nul
    echo Структура сохранена: %DEF_WORK%\cr_%DEF_TABLE%.txt
) else (
    echo ОШИБКА: не создан cr_%DEF_TABLE%.txt & exit /b 1
)

rem --- данные таблицы (pg_dump --data-only) ---
echo >>> Файл: lab6\COPY\pg_dump_data.bat %DEF_TABLE%
call "%~dp0..\COPY\pg_dump_data.bat" "%DEF_TABLE%"
if errorlevel 1 exit /b 1
if exist "%~dp0..\COPY\d_%DEF_TABLE%.txt" (
    copy /y "%~dp0..\COPY\d_%DEF_TABLE%.txt" "%DEF_WORK%\d_%DEF_TABLE%.txt" >nul
    echo Данные сохранены: %DEF_WORK%\d_%DEF_TABLE%.txt
) else (
    echo ОШИБКА: не создан d_%DEF_TABLE%.txt & exit /b 1
)

echo.
echo Содержимое структуры (первые строки):
type "%DEF_WORK%\cr_%DEF_TABLE%.txt" | more +0
echo.
echo Содержимое данных (первые строки):
type "%DEF_WORK%\d_%DEF_TABLE%.txt" | more +0
exit /b 0