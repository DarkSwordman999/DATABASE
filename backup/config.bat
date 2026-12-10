@ECHO OFF
REM config.bat - переменные окружения Резервное копирование: подключение к серверу PostgreSQL
REM с правами владельца/администратора базы BASE и пути к утилитам
CHCP 65001 >NUL
SET PGHOST=localhost
SET PGPORT=5432
SET PGUSER=postgres
REM SET PGPASSWORD=...   (если в pg_hba.conf для localhost задан метод scram-sha-256/md5)
SET PGCLIENTENCODING=UTF8
REM имя базы: base или имя из переменной BACKUP_BASE (./help backup base|dump1|dump2 [база])
SET BASE=base
IF NOT "%BACKUP_BASE%"=="" SET "BASE=%BACKUP_BASE%"
SET "PGBIN=C:\Program Files\PostgreSQL\18\bin"
SET "RAR=C:\Program Files\WinRAR\Rar.exe"
REM рабочий каталог копий: backup\work или каталог из переменной BACKUP_WORK
REM (например, SET BACKUP_WORK=D:\BACKUP_WORK, если на системном диске мало места)
SET "WORK=%~dp0work"
IF NOT "%BACKUP_WORK%"=="" SET "WORK=%BACKUP_WORK%"
REM не выводить замечания сервера (NOTICE) в протокол
SET PGOPTIONS=-c client_min_messages=warning
IF NOT EXIST "%WORK%" MKDIR "%WORK%"
