@ECHO OFF
REM help.cmd - запуск команд SALES из PowerShell или cmd: ./help команда
REM Логика - в helper\help.ps1 (PowerShell-версия сценария h для Git Bash)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0helper\help.ps1" %*
