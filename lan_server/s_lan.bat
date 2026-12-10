@ECHO OFF
REM s_lan.bat <сценарий> [arg1 [arg2 [arg3]]] - клиент К: сценарий в БД sales на сервере С по сети
REM Каталог клиента (например D:\TO_PG) содержит этот файл и подкаталог bin с минимальным
REM набором файлов psql (см. lan_server\client_files.txt). Адрес сервера - IPv4 компьютера с PostgreSQL.
REM Пароль лучше хранить в %APPDATA%\postgresql\pgpass.conf, а не в командном файле.
CHCP 65001 >NUL
REM адрес сервера: переменная LAN_HOST или 192.168.0.102 (IPv4 сервера при выполнении работы);
REM порт и пользователь - LAN_PORT, LAN_USER (./help sales client [пользователь@]хост[:порт] ...)
SET PGHOST=192.168.0.102
IF NOT "%LAN_HOST%"=="" SET "PGHOST=%LAN_HOST%"
SET PGPORT=5432
IF NOT "%LAN_PORT%"=="" SET "PGPORT=%LAN_PORT%"
SET PGUSER=postgres
IF NOT "%LAN_USER%"=="" SET "PGUSER=%LAN_USER%"
SET PGDATABASE=sales
SET PGCLIENTENCODING=UTF8
SET "PATH=C:\Windows\System32;%~dp0bin"
REM запуск из репозитория (без подкаталога bin) - psql установленного PostgreSQL
IF NOT EXIST "%~dp0bin\psql.exe" SET "PATH=C:\Windows\System32;C:\Program Files\PostgreSQL\18\bin"
SET "SCRIPT=%~1"
SET "SCRIPT=%SCRIPT:\=/%"
(ECHO \set arg1 '%~2'& ECHO \set arg2 '%~3'& ECHO \set arg3 '%~4'& ECHO \i '%SCRIPT%') | psql.exe -q -P "null=<null>" -P pager=off -f -
