@ECHO OFF
REM run.bat [дата1 дата2 [поставщик]] - запуск программы Приложения сценария python (Python + pyodbc)
REM Пример: clients\python\run.bat 01.10.2021 31.01.2024 "ООО Турман"
REM Модуль pyodbc: pip install -r clients\python\requirements.txt
REM (если на системном диске нет места - pip install --target D:\PY_LIBS pyodbc; каталог подключается ниже)
SETLOCAL
CHCP 65001 >NUL
IF EXIST D:\PY_LIBS\pyodbc*.pyd SET "PYTHONPATH=D:\PY_LIBS;%PYTHONPATH%"
python -X utf8 "%~dp0sales_report.py" %*
EXIT /B %ERRORLEVEL%
