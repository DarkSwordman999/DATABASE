#!/bin/bash
# =====================================================================
#  h - сценарии работы с торговой базой SALES
#  Работает в Git Bash под Windows из корня проекта: ./h <команда> [параметры]
#  PostgreSQL - через psql, MS SQL Server (Миграция, Отчёты SQL Server) и сборка расширения C - через .bat
# =====================================================================
cd "$(dirname "$0")" || exit 1

export PGHOST=${PGHOST:-localhost}
export PGPORT=${PGPORT:-5432}
export PGUSER=${PGUSER:-postgres}
export PGDATABASE=${PGDATABASE:-sales}
export PGCLIENTENCODING=UTF8
export MSYS_NO_PATHCONV=1

# psql-сценарий с параметрами arg1..arg3 (как s.bat): параметры передаются через stdin
# командами \set, т.к. psql под Windows получает argv в CP1251 и кириллица в -v ломается.
# Вывод проходит через helper/fixenc.pl (служебные сообщения psql приходят в CP1251).
# RUN_STOP=1 run ... - с ON_ERROR_STOP: при ошибке psql останавливается, run возвращает его код
run() {
    local file="$1"; shift
    if [ ! -f "$file" ]; then
        echo "ОШИБКА: Файл $file не найден"
        exit 1
    fi
    echo ">>> Файл: $file"
    {
        [ -n "$RUN_STOP" ] && printf '\\set ON_ERROR_STOP on\n'
        local i=1
        for a in "$1" "$2" "$3" "$4" "$5"; do
            printf "\\\\set arg%d '%s'\n" "$i" "${a//\'/\'\'}"
            i=$((i + 1))
        done
        printf "\\\\i '%s'\n" "$file"
    } | psql -q -X -P pager=off -P "null=<null>" -f - 2>&1 | perl helper/fixenc.pl
    return "${PIPESTATUS[1]}"
}

# psql-сценарий в системной базе postgres (как s1.bat)
run_pg() {
    echo ">>> Файл: $1 (база postgres)"
    PGDATABASE=postgres psql -q -X -P pager=off -f "$1" 2>&1 | perl helper/fixenc.pl
}

# командный файл Windows: путь в формате Windows, параметры как есть
bat() {
    echo ">>> Файл: $1"
    local file; file=$(cygpath -w "$1"); shift
    cmd.exe /c "$file" "$@"
}

# адрес сервера [пользователь@]хост[:порт] -> переменные ${1}HOST, ${1}PORT, ${1}USER
set_addr() {
    local addr=$2
    if [[ "$addr" == *@* ]]; then export "${1}USER=${addr%%@*}"; addr=${addr#*@}; fi
    if [[ "$addr" == *:* ]]; then export "${1}PORT=${addr##*:}"; addr=${addr%:*}; fi
    export "${1}HOST=$addr"
}

need_variant() {
    if [ "$1" != "20" ] && [ "$1" != "22" ]; then
        echo "ОШИБКА: Укажите сценарий 20 или 22"
        exit 1
    fi
}

# команды-аналоги TAXI-db: таблица helper/menu.txt (код|файл|параметры|обязательных|описание|пример|типы)
show_menu() {
    local code file params req desc ex cmd pad
    local LC_ALL=C.UTF-8     # длина строки ${#cmd} - в символах, а не в байтах
    while IFS='|' read -r code file params req desc ex types; do
        case "$code" in
            ''|'#'*) continue ;;
            '== '*) echo ""; echo "================== БАЗА SALES: ${code#== } =================="; continue ;;
        esac
        cmd="./h $code${params:+ $params}"
        pad=$((36 - ${#cmd})); [ $pad -lt 0 ] && pad=0
        printf '  %s%*s - %s  [%s]\n' "$cmd" $pad '' "$desc" "$file"
        [ -n "$ex" ] && printf '  %36s   пример: ./h %s %s\n' '' "$code" "$ex"
    done < helper/menu.txt
}

need_task() {
    if [ "$1" != "1" ] && [ "$1" != "2" ]; then
        echo "ОШИБКА: Укажите номер задания 1 или 2"
        exit 1
    fi
}

# ---------------- проверка параметров (helper/args.txt, helper/menu.txt) ----------------
# param_error тип значение - текст ошибки формата (пусто - значение подходит); типы - helper/args.txt
param_error() {
    local v=$2 re_date='^[0-9]{2}\.[0-9]{2}\.[0-9]{4}$' re_year='^(19|20)[0-9]{2}$'
    case "$1" in
        variant) [[ $v == 20 || $v == 22 ]] || echo "нужен сценарий 20 или 22" ;;
        int)     [[ $v =~ ^[1-9][0-9]*$ ]] || echo "нужно целое число больше 0" ;;
        n)       [[ $v =~ ^[0-9]+$ ]] || echo "нужно целое число (0 и больше)" ;;
        *#)      [[ $v =~ ^[0-9]+$ ]] || echo "нужен код - целое число" ;;
        num)     [[ $v =~ ^[0-9]+(\.[0-9]+)?$ ]] || echo "нужно число, дробная часть через точку (например 8.5)" ;;
        signednum) [[ $v =~ ^-?[0-9]+(\.[0-9]+)?$ ]] || echo "нужно число, дробная часть через точку (например 8.5)" ;;
        year)    [[ $v =~ $re_year ]] || echo "нужен год ГГГГ (например 2019)" ;;
        date)    [[ $v =~ $re_date ]] &&
                 [ "$(date -d "${v:6:4}-${v:3:2}-${v:0:2}" +%d.%m.%Y 2>/dev/null)" = "$v" ] ||
                 echo "нужна дата ДД.ММ.ГГГГ (например 01.07.2019)" ;;
        dow)     case $v in пн|вт|ср|чт|пт|сб|вс) ;; *) echo "нужен день недели: пн вт ср чт пт сб вс" ;; esac ;;
        season)  case $v in зима|весна|лето|осень) ;; *) echo "нужно время года: зима весна лето осень" ;; esac ;;
        idx)     [[ $v == btree || $v == hash ]] || echo "нужен тип индекса btree или hash" ;;
        one)     [ "$v" = 1 ] || echo "допустимо только 1 (с условием WHERE)" ;;
        size)    [[ $v =~ ^[1-9][0-9]*[kKmMgG]?$ ]] || echo "нужен размер тома: число с k, m или g (например 8k)" ;;
        cs)      [[ $v == *.cs ]] && { [ -f "clients/dotnet/$v" ] || [ -f "$v" ]; } ||
                 echo "нужен существующий файл .cs (в clients/dotnet)" ;;
    esac
}

# check_params команда обязательных "типы" "использование" "пример" параметры...
# Число и формат параметров, порядок дат/годов; значения из базы - helper/check_db.sql
# (PostgreSQL) или migration/check_db.sql (MS SQL Server, команды migration, sql_reports, clients).
# При ошибке - сообщение, использование и выход с кодом 1
check_params() {
    local cmd=$1 req=$2 usage=$4 ex=$5 err="" v i=0 given=0 prev="" pv=""
    local -a t=($3) db=()
    shift 5
    for v in "$@"; do [ -n "$v" ] && given=$((given + 1)); done
    if [ $# -gt ${#t[@]} ]; then
        err="лишние параметры: ${*:${#t[@]}+1}"
    elif [ "$given" -lt "$req" ]; then
        err="не хватает параметров (обязательных: $req)"
    fi
    for v in "$@"; do
        [ -n "$err" ] && break
        if [ -n "$v" ]; then
            err=$(param_error "${t[$i]}" "$v")
            if [ -n "$err" ]; then err="параметр $((i + 1)) «$v»: $err"; break; fi
            # две даты или два года подряд: первый не позже второго
            if [ "${t[$i]}" = "$prev" ] && [ -n "$pv" ] &&
               { [[ $prev == date && "${pv:6:4}${pv:3:2}${pv:0:2}" > "${v:6:4}${v:3:2}${v:0:2}" ]] ||
                 [[ $prev == year && $pv > $v ]]; }; then
                err="начало периода $pv позже конца $v"; break
            fi
            case "${t[$i]}" in
                cat|cat~|prov|prov#|goods|goods#|client#|surname|emp|emp#|district#) db+=("${t[$i]}" "$v") ;;
            esac
        fi
        prev=${t[$i]}; pv=$v; i=$((i + 1))
    done
    if [ -n "$err" ]; then
        echo "ОШИБКА: $err"
        echo "Использование: $cmd${usage:+ $usage}"
        [ -n "$ex" ] && echo "Пример:        $cmd $ex"
        exit 1
    fi
    [ ${#db[@]} -eq 0 ] && return
    # миграция, отчёты SQL Server и приложения работают с MS SQL Server - значения проверяются там (данные могут отличаться)
    if [[ $cmd =~ \ lr[678]\  ]]; then
        echo ">>> Файл: migration/check_db.sql (MS SQL Server)"
        cmd.exe /c "$(cygpath -w migration/s.bat)" "$(cygpath -w migration/check_db.sql)" "${db[@]}"
    else
        RUN_STOP=1 run helper/check_db.sql "${db[@]}"
    fi
    case $? in
        0) ;;
        3) exit 1 ;;
        *) echo "ВНИМАНИЕ: значения параметров не проверены по базе (нет подключения)" ;;
    esac
}

# check_cmd префикс слова команды и параметры: строка helper/args.txt по первым 3, 2 или 1
# словам (префикс - для подсказки: "./h" или "./h srv"); команда без строки не проверяется
check_cmd() {
    local pre=$1 n key line req types usage
    shift
    for n in 3 2 1; do
        [ $# -lt $n ] && continue
        key="${*:1:$n}"
        line=$(awk -F'|' -v k="$key" '$1 == k { print; exit }' helper/args.txt)
        [ -z "$line" ] && continue
        IFS='|' read -r key req types usage <<< "$line"
        check_params "$pre $key" "$req" "$types" "$usage" "" "${@:n+1}"
        return
    done
}

# справка по блокам: help_<блок> выводит один раздел (./h short <блок>), ./h - все разделы
help_sales() {
    echo "================== SALES: БАЗА И ЗАДАНИЯ =================="
    echo "  ./h db              - загрузить SALES в пустую базу  [DATA/bootstrap.sql]"
    echo "  ./h counts          - количество строк в таблицах  [helper/counts.sql]"
    echo "  ./h supply-by-category [дата1 дата2 [категория]]  - объём поставок по категории и кварталу  [tasks/v20_task1.sql]"
    echo "                                         пример: ./h supply-by-category 01.01.2021 31.12.2022 мебель"
    echo "  ./h sales-by-weekday [год1 год2 [день недели]]  - продажи (шт) по дню недели и району  [tasks/v20_task2.sql]"
    echo "                                         пример: ./h sales-by-weekday 2019 2023 пн"
    echo "  ./h revenue-by-supplier [дата1 дата2 [поставщик]]  - выручка по поставщику и декаде  [tasks/v22_task1.sql]"
    echo "                                         пример: ./h revenue-by-supplier 01.07.2019 30.06.2023 \"ООО Турман\""
    echo "  ./h spending-by-season [год1 год2 [время года]]   - затраты клиентов по сезону и полу  [tasks/v22_task2.sql]"
    echo "                                         пример: ./h spending-by-season 2018 2022 зима"
    echo "  ./h all             - все 4 задания с параметрами по умолчанию  [tasks/*.sql]"
    echo "  ./h sales lan         - настроить pg_hba.conf и брандмауэр для сети (от администратора)  [lan_server/setup_lan.ps1]"
    echo "  ./h sales client [адрес] сценарий [a1 a2 a3] - сценарий через s_lan.bat на сервере в сети (по умолч. postgres@192.168.0.102:5432)  [lan_server/s_lan.bat]"
    echo "                                         пример: ./h sales client 192.168.0.102 tasks/v20_task1.sql 01.01.2021 31.12.2022 мебель"
    echo "                                                 ./h sales client postgres@192.168.0.102:5432 tasks/v22_task1.sql 01.07.2019 30.06.2023 \"ООО Турман\""
    echo "  ./h srv [адрес] [check]   - сервер в сети PMII (по умолч. stud@192.168.1.50:5432): подключение и таблицы  [lan_server/check_server.sql]"
    echo "                                         пример: ./h srv 192.168.1.50 check"
    echo "  ./h srv [адрес] v20|v22 1|2 [параметры] - задание сценария на сервере в сети  [tasks/vNN_taskN.sql]"
    echo "                                         пример: ./h srv 192.168.1.50 v20 1 01.01.2021 31.12.2022 мебель"
    echo "                                                 ./h srv stud@192.168.1.50:5432 v22 2 2018 2022 зима"
    echo "  ./h srv [адрес] all       - проверка и все 4 задания на сервере; ./h srv [адрес] psql - консоль"
    echo "  (адрес - [пользователь@]хост[:порт]; пароль - SRV_PASS или pgpass.conf)"
}

help_indexes() {
    echo "================== ПРОИЗВОДИТЕЛЬНОСТЬ: ОБЪЁМНАЯ БД, ИНДЕКСЫ, EXPLAIN, СРАВНЕНИЕ ПЛАНОВ =================="
    echo "  ./h indexes gen [N]           - ПРОДАЖА: N псевдослучайных записей (по умолч. 2 000 000)  [big_db_indexes/add_data.sql]"
    echo "                                         пример: ./h indexes gen 2000000"
    echo "  ./h indexes restore           - вернуть 1000 записей ПРОДАЖА из исходного набора SALES  [big_db_indexes/restore_sales.sql]"
    echo "  ./h indexes tbs [каталог]     - вынести ПРОДАЖА в табличное пространство (D:/PG_TBS)  [big_db_indexes/tablespace.sql]"
    echo "                                         пример: ./h indexes tbs D:/PG_TBS"
    echo "  ./h indexes time 20|22 [замеров]   - время запроса (*) по CURRENT_TIME (по умолч. 5 замеров)  [big_db_indexes/time_current.sql, запрос big_db_indexes/vNN_query.sql]"
    echo "                                         пример: ./h indexes time 20 5      ./h indexes time 22 10"
    echo "  ./h indexes timing 20|22 [замеров] - время запроса (*) по \\timing on (по умолч. 5 замеров)  [big_db_indexes/time_timing.sql, запрос big_db_indexes/vNN_query.sql]"
    echo "                                         пример: ./h indexes timing 20 5    ./h indexes timing 22 10"
    echo "  ./h indexes idx 20|22         - индексы ПРОДАЖА и таблицы-справочника  [big_db_indexes/idx_names.sql]"
    echo "                                         пример: ./h indexes idx 20      ./h indexes idx 22"
    echo "  ./h indexes idx1 20|22 [btree|hash] - создать индекс ПРОДАЖА по полю-ссылке (по умолч. btree)  [big_db_indexes/idx_1.sql]"
    echo "                                         пример: ./h indexes idx1 20 btree      ./h indexes idx1 22 hash"
    echo "  ./h indexes idx0 20|22        - удалить индекс ПРОДАЖА по полю-ссылке  [big_db_indexes/idx_0.sql]"
    echo "                                         пример: ./h indexes idx0 20      ./h indexes idx0 22"
    echo "  ./h indexes pk1 20|22         - справочник с PRIMARY KEY  [big_db_indexes/create_ref0.sql]"
    echo "                                         пример: ./h indexes pk1 20      ./h indexes pk1 22"
    echo "  ./h indexes pk0 20|22         - справочник без PRIMARY KEY  [big_db_indexes/create_ref1.sql]"
    echo "                                         пример: ./h indexes pk0 20      ./h indexes pk0 22"
    echo "  ./h indexes copy 20|22        - перезагрузить справочник из DATA/SOURCE  [big_db_indexes/copy_ref.sql]"
    echo "                                         пример: ./h indexes copy 20      ./h indexes copy 22"
    echo "  ./h indexes explain 20|22 [1] - EXPLAIN / EXPLAIN ANALYZE (1 - с WHERE)  [big_db_indexes/explain.sql, запрос big_db_indexes/vNN_config.sql]"
    echo "                                         пример: ./h indexes explain 20 1      ./h indexes explain 22"
    echo "  ./h indexes measure 20|22 [прогонов] - протокол замеров (по умолч. 3 прогона) -> results/indexes_vNN_results.txt  [big_db_indexes/measure.sql, запросы big_db_indexes/vNN_config.sql]"
    echo "                                         пример: ./h indexes measure 20 3      ./h indexes measure 22 5"
    echo "  ./h indexes results 20|22     - показать протокол замеров  [results/indexes_vNN_results.txt]"
    echo "                                         пример: ./h indexes results 20      ./h indexes results 22"
    echo "  (запрос (*) и настройки сценария: big_db_indexes/vNN_query.sql, big_db_indexes/vNN_config.sql, big_db_indexes/config.sql)"
    echo "  --- сравнение планов запросов: индексы и время запроса сценария (big_db_indexes/def_*.sql) ---"
    echo "  ./h indexes def 20 [all] [\"поставщик1\" \"поставщик2\"] - в.20: задания 1-3 подряд  [big_db_indexes/def_z_all.sql, запрос big_db_indexes/def_vNN_query.sql]"
    echo "                                         пример: ./h indexes def 20 all \"ООО Турман\" \"ЧП Загорье\""
    echo "  ./h indexes def 22 [all] [категория]  - в.22: задания 1-3 подряд  [big_db_indexes/def_z_all.sql, запрос big_db_indexes/def_vNN_query.sql]"
    echo "                                         пример: ./h indexes def 22 all мебель"
    echo "  ./h indexes def 20|22 1 [параметры] - 1) запрос сценария и результат  [big_db_indexes/def_z1_query.sql, запрос big_db_indexes/def_vNN_query.sql]"
    echo "                                         пример: ./h indexes def 20 1 \"ООО Турман\" \"ЧП Загорье\"      ./h indexes def 22 1 мебель"
    echo "  ./h indexes def 20|22 2 [параметры] - 2) в.20 без индексов (показ: индексов 0, в плане не используются), в.22 с индексом ПРОДАЖА(товар) btree: 5 замеров в мс, минимум, EXPLAIN ANALYZE  [big_db_indexes/def_z2_noidx.sql, запрос big_db_indexes/def_vNN_query.sql]"
    echo "                                         пример: ./h indexes def 20 2 \"ООО Турман\" \"ЧП Загорье\"      ./h indexes def 22 2 мебель"
    echo "  ./h indexes def 20|22 3 [параметры] - 3) индексы сценария, 5 замеров в мс, минимум, EXPLAIN ANALYZE, использование индексов в плане  [big_db_indexes/def_z3_idx.sql, запрос big_db_indexes/def_vNN_query.sql]"
    echo "                                         пример: ./h indexes def 20 3 \"ООО Турман\" \"ЧП Загорье\"      ./h indexes def 22 3 мебель"
    echo "  ./h indexes def 20|22 idx         - индексы таблиц запроса сценария  [big_db_indexes/def_show_idx.sql]"
    echo "                                         пример: ./h indexes def 20 idx      ./h indexes def 22 idx"
    echo "  ./h indexes def 20|22 idx_drop    - удалить индексы задания 3 своего сценария (def20_* / def22_*), остальные и PRIMARY KEY не трогаются  [big_db_indexes/def_idx_drop.sql]"
    echo "                                         пример: ./h indexes def 20 idx_drop      ./h indexes def 22 idx_drop"
    echo "  ./h indexes def 20|22 idx_add     - создать индексы задания 3 своего сценария (def20_* / def22_*) без замеров  [big_db_indexes/def_idx_add.sql]"
    echo "                                         пример: ./h indexes def 20 idx_add      ./h indexes def 22 idx_add"
    echo "  ./h indexes def restore           - удалить индексы защиты, вернуть PRIMARY KEY  [big_db_indexes/def_restore.sql]"
    echo "  (нужна объёмная ПРОДАЖА: ./h indexes gen; в.20 по умолч. \"ООО Турман\" \"ЧП Загорье\", в.22 - мебель)"
    echo "  (параметры проверяются до запуска: поставщики - из ПОСТАВЩИК и разные, категория - из КАТЕГОРИЯ; при ошибке - список допустимых)"
}

help_catalog() {
    printf '%s\n' '  ./h catalog install   - создать торговый каталог' '  ./h catalog check     - проверить ограничения каталога с откатом'
}

help_backup() {
    echo "================== Резервное копирование: РЕЗЕРВНОЕ КОПИРОВАНИЕ =================="
    echo "  ./h backup all [20|22 [каталог]] - пп. 1-10 целиком -> results/backup_vNN_protocol.txt  [backup/run_all.bat]"
    echo "                                         пример: ./h backup all 20      ./h backup all 22 D:/BACKUP_WORK"
    echo "  ./h backup base [база]       - создать базу (по умолч. base) из данных SALES  [backup/create_base.bat]"
    echo "                                         пример: ./h backup base base"
    echo "  ./h backup tasks N [база] [20|22] - контрольные задачи сценария -> taskN-01..03  [backup/tasks.bat]"
    echo "                                         пример: ./h backup tasks 0 base 20      ./h backup tasks 0 base 22"
    echo "  ./h backup dump1|dump2 [база] - pg_dump в файл / rar  [backup/dump-1.bat, dump-2.bat]"
    echo "                                         пример: ./h backup dump1 base      ./h backup dump2 base"
    echo "  ./h backup dump3 [том [база]] - pg_dump в многотомный rar (размер тома, по умолч. 8k)  [backup/dump-3.bat]"
    echo "                                         пример: ./h backup dump3 10k base"
    echo "  ./h backup dumpn N [база]  - pg_dump в rar ровно из N томов (N=1 - однотомный base_rar.rar)  [backup/dump-n.bat]"
    echo "                                         пример: ./h backup dumpn 3      ./h backup dumpn 1 base"
    echo "  --- проверка восстановления: удалить базу и восстановить из архива, задача сценария (backup/def_restore.bat) ---"
    echo "  ./h backup drop [база]     - удалить базу (по умолч. base): DROP DATABASE ... WITH (FORCE)  [backup/drop.bat]"
    echo "                                         пример: ./h backup drop      ./h backup drop base"
    echo "  ./h backup restore N [база] - восстановить базу из N-томного rar-архива (N - любое): N=1 - base_rar.rar, N>=2 - base_rarM.part1..N.rar; нет архива из N томов - имеющийся перепаковывается  [backup/restore.bat]"
    echo "                                         пример: ./h backup restore 1      ./h backup restore 3      ./h backup restore 7"
    echo "  ./h backup def 20 [дата1 дата2 [категория]] - в.20: DROP base, восстановление из однотомного base_rar.rar, задача 1  [backup/def_restore.bat, tasks/v20_task1.sql]"
    echo "                                         пример: ./h backup def 20      ./h backup def 20 21.08.2020 20.08.2023 мебель"
    echo "  ./h backup def 22 [год1 год2 [время года]] - в.22: DROP base, восстановление из многотомного base_rarM.part*.rar, задача 2  [backup/def_restore.bat, tasks/v22_task2.sql]"
    echo "                                         пример: ./h backup def 22      ./h backup def 22 2018 2022 зима"
    echo "  (каталог копий по умолч. backup/work; база по умолч. base, настройки - backup/config.bat)"
}

help_sku() {
    printf '%s\n' '  ./h sku install путь_к_DLL  - подключить нормализацию артикула на C'
}

help_migration() {
    echo "================== Миграция: КОПИРОВАНИЕ В MS SQL SERVER =================="
    echo "  ./h migration setup             - проверка сервера (база NEW1, таблица temp1)  [migration/s_TCP.bat + migration/SETUP/*]"
    echo "  ./h migration sel2              - собрать фильтр sel2.exe  [migration/COPY/make_sel2.bat]"
    echo "  ./h migration createdb          - создать базу SALES в MS SQL Server  [migration/COPY/create_DB]"
    echo "  ./h migration copy              - скопировать все таблицы sales из PostgreSQL  [migration/COPY/copy_to_MS_SQL.bat]"
    echo "  ./h migration disp              - проверить скопированные таблицы  [migration/COPY/disp.bat]"
    echo "  ./h migration v20|v22 1|2 [параметры] - задания сценария в MS SQL Server (параметры - как ./h v20|v22)  [migration/tasks/vNN_taskN.sql]"
    echo "                                         пример: ./h migration v20 1 21.08.2020 20.08.2023 мебель      ./h migration v20 2 2019 2023 пн"
    echo "                                                 ./h migration v22 1 01.07.2019 30.06.2023 \"ООО Турман\"      ./h migration v22 2 2018 2022 зима"
    echo "  ./h migration console           - консоль sqlcmd  [migration/s0.bat]"
    echo "  ./h migration def 20|22   - выполнить все этапы (20: КАТЕГОРИЯ, 22: КЛИЕНТ)  [migration/def/def_z_all.bat]"
    echo "  ./h migration def drop [20|22] - удалить таблицу сценария в MS SQL Server  [migration/def/def_z1_drop.bat]"
    echo "  ./h migration def dump [20|22] - выгрузить структуру и данные из PostgreSQL с актом времени  [migration/def/def_z2_dump.bat]"
    echo "  ./h migration def create [20|22] - создать и заполнить таблицу, вывести данные и число строк  [migration/def/def_z3_create.bat]"
    echo "  ./h migration def count [20|22] - показать число строк в PostgreSQL и MS SQL Server  [migration/def/def_z3_count.bat]"
    echo "  ./h migration def rollback 20|22 - восстановить SALES из копии перед удалением  [migration/def/def_snapshot.bat]"
    echo "  ./h migration def restore - перекопировать все таблицы из PostgreSQL в MS SQL Server  [migration/def/def_restore.bat]"
}

help_sql_reports() {
    echo "================== Отчёты SQL Server: ПРЕДСТАВЛЕНИЯ И ФУНКЦИИ MS SQL SERVER =================="
    echo "  ./h sql_reports rollback          - восстановить SALES из копии перед sql_reports create  [migration/def/def_snapshot.bat]"
    echo "  ./h sql_reports create            - создать представления и функции  [sql_server_reports/create_objects.sql]"
    echo "  ./h sql_reports 1 [D1 D2 P M [N]] - премия сотрудников (N - имя сотрудника)  [sql_server_reports/calculate1.sql]"
    echo "                                         пример: ./h sql_reports 1 01.01.2021 30.06.2021 8.5 10.5 Андрей"
    echo "  ./h sql_reports 2 [D1 D2 alpha [G]] - затраты на хранение (G - товар)  [sql_server_reports/calculate2.sql]"
    echo "                                         пример: ./h sql_reports 2 01.01.2021 30.06.2021 0.5 плащ"
    echo "  ./h sql_reports def 20|22         - в.20: граничные значения P и M; в.22: ошибки при отрицательных P и M  [sql_server_reports/def_bonus.bat]"
}

help_clients() {
    echo "================== Приложения: ПРОГРАММЫ С ДАННЫМИ MS SQL SERVER =================="
    echo "  ./h clients build [файл.cs]   - компиляция программы C# (по умолч. SalesReport.cs)  [clients/dotnet/cs.bat]"
    echo "                                         пример: ./h clients build SalesReport.cs"
    echo "  ./h clients dotnet [D1 D2 [категория]] - C#: продажи (шт) по категории и кварталу  [clients/dotnet/run.bat]"
    echo "                                         пример: ./h clients dotnet 01.07.2019 30.06.2023 мебель"
    echo "  ./h clients python [D1 D2 [поставщик]] - Python: затраты клиентов по поставщику и декаде  [clients/python/run.bat]"
    echo "                                         пример: ./h clients python 01.10.2021 31.01.2024 \"ООО Турман\""
}

help_taxi() { show_menu; }

help_sql() {
    echo "================== ЗАПУСК SQL-ФАЙЛОВ =================="
    echo "  ./h файл.sql [a1 .. a5]   - выполнить любой psql-сценарий с параметрами arg1..arg5"
    echo "  ./h psql                  - консоль psql (база sales)"
    echo "  ./h tree [all|git] [папка] - дерево файлов проекта (как tree /f, кириллица в UTF-8): all - все файлы, кроме .git (по умолч.), git - только файлы git"
    echo "                                         пример: ./h tree      ./h tree git      ./h tree all catalog"
}

# дерево файлов проекта (аналог tree /f в UTF-8, вывод как у ./help tree): внутри папки сначала
# файлы, затем подпапки, порядок - по кодам символов; TREE_GIT=1 - только файлы git
tree_dirs=0; tree_files=0
declare -A tree_tracked tree_tracked_dir
show_tree() {                   # show_tree <папка от корня или ""> <префикс>
    local rel=$1 prefix=$2 e r bar i last
    local -a files=() dirs=()
    while IFS= read -r e; do
        [ "$e" = ".git" ] && continue
        r=${rel:+$rel/}$e
        if [ -d "${rel:-.}/$e" ]; then
            [ -n "$TREE_GIT" ] && [ -z "${tree_tracked_dir[$r]}" ] && continue
            dirs+=("$e")
        else
            [ -n "$TREE_GIT" ] && [ -z "${tree_tracked[$r]}" ] && continue
            files+=("$e")
        fi
    done < <(ls -A1 "${rel:-.}" | LC_ALL=C sort)
    if [ ${#dirs[@]} -gt 0 ]; then bar='│   '; else bar='    '; fi
    for e in "${files[@]}"; do echo "$prefix$bar$e"; tree_files=$((tree_files + 1)); done
    if [ ${#files[@]} -gt 0 ]; then r="$prefix$bar"; echo "${r%"${r##*[! ]}"}"; fi
    for ((i = 0; i < ${#dirs[@]}; i++)); do
        last=$([ $i -eq $((${#dirs[@]} - 1)) ] && echo 1)
        if [ -n "$last" ]; then echo "$prefix└───${dirs[$i]}"; else echo "$prefix├───${dirs[$i]}"; fi
        tree_dirs=$((tree_dirs + 1))
        if [ -n "$last" ]; then show_tree "${rel:+$rel/}${dirs[$i]}" "$prefix    "
        else show_tree "${rel:+$rel/}${dirs[$i]}" "$prefix│   "; fi
    done
}

# ./h short - список блоков справки и команды для вывода каждого из них
show_short() {
    echo "============================================="
    echo "  SALES: КРАТКАЯ СПРАВКА"
    echo "============================================="
    echo "  Справка по отдельным разделам:"
    echo "  ./h short sales       - SALES: загрузка данных, отчёты и сетевой доступ"
    echo "  ./h short indexes       - Индексы и замеры: объёмная БД, индексы, EXPLAIN и сравнение планов запросов (indexes ..., indexes def ...)"
    echo "  ./h short catalog   - упаковки и точный пересчёт единиц"
    echo "  ./h short backup       - Резервное копирование и проверка восстановления"
    echo "  ./h short sku       - нормализация артикулов на C"
    echo "  ./h short migration       - Перенос SALES в SQL Server и сверка результатов"
    echo "  ./h short sql_reports       - Премии сотрудников и стоимость хранения в SQL Server"
    echo "  ./h short clients       - Приложения: программы с данными MS SQL Server (clients ...)"
    echo "  ./h short taxi      - база SALES: аналоги команд TAXI-db (01 ... 204)  [helper/menu.txt]"
    echo "  ./h short sql       - запуск SQL-файлов, консоль psql, дерево проекта (файл.sql, psql, tree)"
    echo ""
    echo "  пример: ./h short sales      ./h short indexes"
    echo "  ./h                 - вся справка сразу (без примеров запуска)"
    echo "  ./h example         - вся справка сразу с примерами запуска"
}

if [ "$1" = "short" ]; then
    if [ -z "$2" ]; then
        show_short
    elif declare -F "help_$2" >/dev/null; then
        "help_$2"
    else
        echo "ОШИБКА: Неизвестный блок справки $2 (./h short - список блоков)"
        exit 1
    fi
    exit 0
fi

# ./h - вся справка без строк "пример: ...", ./h example - с примерами
full_help() {
    echo "============================================="
    echo "  SALES: КОМАНДЫ БАЗЫ ДАННЫХ"
    echo "============================================="
    echo "  В [] - файл, который выполняет команда; при запуске он выводится строкой \">>> Файл: ...\"."
    echo "  Обработчик каждой команды - сценарий h (case, ветвь с именем команды)."
    echo "  Справка по одному разделу: ./h short - список блоков, ./h short indexes - только «Индексы и замеры»."
    echo "  Параметры проверяются до запуска: число, формат (даты, годы, числа, 20|22), значения из базы"
    echo "  (категория, поставщик, коды); при ошибке команда не выполняется [helper/args.txt, helper/menu.txt]."
    if [ "$1" = "example" ]; then
        echo "  Справка с примерами запуска; без примеров: ./h"
    else
        echo "  Справка без примеров запуска; с примерами: ./h example, по блоку: ./h short <блок>"
    fi
    echo ""
    help_sales
    echo ""
    help_indexes
    echo ""
    help_catalog
    echo ""
    help_backup
    echo ""
    help_sku
    echo ""
    help_migration
    echo ""
    help_sql_reports
    echo ""
    help_clients
    help_taxi
    echo ""
    help_sql
}

if [ -z "$1" ] || [ "$1" = "example" ]; then
    if [ $# -gt 1 ]; then
        echo "ОШИБКА: лишние параметры: ${*:2}"
        echo "  ./h  или  ./h example"
        exit 1
    fi
    if [ "$1" = "example" ]; then full_help example; exit 0; fi
    full_help | grep -v -E '^ *пример:|^ {40,}\./h '   # пример и его строки-продолжения
    exit 1
fi

# ./h tree [all|git] [папка] - дерево файлов проекта
if [ "$1" = "tree" ]; then
    mode=${2:-all}
    if [ $# -gt 3 ] || { [ "$mode" != all ] && [ "$mode" != git ]; }; then
        echo "ОШИБКА: ./h tree [all|git] [папка]   (all - все файлы, кроме .git; git - только файлы git)"
        exit 1
    fi
    rel=${3//\\//}; rel=${rel#/}; rel=${rel%/}
    if [ -n "$rel" ] && [ ! -d "$rel" ]; then echo "ОШИБКА: нет папки $3 в проекте"; exit 1; fi
    if [ "$mode" = git ]; then
        TREE_GIT=1
        while IFS= read -r f; do
            tree_tracked[$f]=1
            while [[ $f == */* ]]; do f=${f%/*}; tree_tracked_dir[$f]=1; done
        done < <(git -c core.quotepath=false ls-files)
        echo "Дерево проекта: ${rel:-.} (файлы git)"
    else
        echo "Дерево проекта: ${rel:-.} (все файлы, кроме .git)"
    fi
    show_tree "$rel" ""
    echo "Папок: $tree_dirs, файлов: $tree_files"
    exit 0
fi

if [[ "$1" == *.sql ]]; then
    f="$1"; shift
    run "$f" "$@"
    exit 0
fi

# команды-аналоги TAXI-db (./h 01 ... ./h 204): файл и параметры - из helper/menu.txt
if [[ "$1" =~ ^[0-9]+$ ]] && line=$(grep -m1 "^$1|" helper/menu.txt); then
    IFS='|' read -r code file params req desc ex types <<< "$line"
    shift
    check_params "./h $code" "$req" "$types" "${params:+$params   }($desc)" "$ex" "$@"
    echo ">>> ./h $code - $desc"
    run "$file" "$@"
    exit 0
fi

# сравнение планов запросов: ./h indexes def 20|22 [шаг] [параметры] и ./h indexes def restore (big_db_indexes/def_*.sql)
# аргументы функции: сценарий, шаг, параметры запроса
indexes_def() {
    if [ "$1" = "restore" ]; then
        if [ $# -gt 1 ]; then echo "ОШИБКА: у ./h indexes def restore нет параметров"; exit 1; fi
        run big_db_indexes/def_restore.sql; exit 0
    fi
    need_variant "$1"
    local step=${2:-all} f max
    # параметров запроса: в.20 - не больше двух поставщиков, в.22 - одна категория
    max=$([ "$1" = "20" ] && echo 4 || echo 3)
    case "$step" in idx|idx_drop|idx_add) max=2 ;; esac
    if [ $# -gt $max ]; then
        echo "ОШИБКА: лишние параметры: ${*:$((max + 1))}"
        echo "  ./h indexes def 20 [all|1|2|3] [\"поставщик1\" \"поставщик2\"]   ./h indexes def 22 [all|1|2|3] [категория]"
        echo "  ./h indexes def 20|22 idx|idx_drop|idx_add   ./h indexes def restore"
        exit 1
    fi
    case "$step" in
        all) f=big_db_indexes/def_z_all.sql ;;
        1)   f=big_db_indexes/def_z1_query.sql ;;
        2)   f=big_db_indexes/def_z2_noidx.sql ;;
        3)   f=big_db_indexes/def_z3_idx.sql ;;
        idx)      run big_db_indexes/def_show_idx.sql "$1"; exit 0 ;;
        idx_drop) run big_db_indexes/def_idx_drop.sql "$1"; exit 0 ;;
        idx_add)  run big_db_indexes/def_idx_add.sql "$1"; exit 0 ;;
        *)   echo "ОШИБКА: ./h indexes def 20|22 [all|1|2|3|idx|idx_drop|idx_add] [параметры]  или  ./h indexes def restore"; exit 1 ;;
    esac
    # поставщики (в.20) или категория (в.22) должны быть в базе - иначе задание не запускается
    RUN_STOP=1 run big_db_indexes/def_check_args.sql "$1" "$3" "$4" || exit 1
    run "$f" "$1" "$3" "$4"
}

# число и формат параметров команды - по helper/args.txt
case "$1" in
    supply-by-category) shift; set -- v20 1 "$@" ;;
    sales-by-weekday) shift; set -- v20 2 "$@" ;;
    revenue-by-supplier) shift; set -- v22 1 "$@" ;;
    spending-by-season) shift; set -- v22 2 "$@" ;;
esac
check_cmd ./h "$@"

case "$1" in
    # ------------------------------ SALES ------------------------------
    db)
        RUN_STOP=1 run DATA/bootstrap.sql
        exit $?
        ;;
    counts) run helper/counts.sql ;;
    v20|v22)
        need_task "$2"
        run "tasks/$1_task$2.sql" "$3" "$4" "$5"
        ;;
    all)
        for t in v20_task1 v20_task2 v22_task1 v22_task2; do
            run "tasks/$t.sql"
        done
        ;;

    sales)
        case "$2" in
            lan)    powershell -ExecutionPolicy Bypass -File lan_server/setup_lan.ps1 ;;
            client)
                # необязательный адрес сервера перед сценарием: [пользователь@]хост[:порт]
                if [ -n "$4" ] && [ ! -f "$3" ] && [ -f "$4" ]; then
                    set_addr LAN_ "$3"
                    set -- "$1" "$2" "${@:4}"
                fi
                if [ -z "$3" ]; then echo "Использование: ./h sales client [пользователь@]хост[:порт] сценарий [a1 a2 a3]"; exit 1; fi
                if [ ! -f "$3" ]; then echo "ОШИБКА: сценарий $3 не найден"; exit 1; fi
                if [ -n "$7" ]; then echo "ОШИБКА: лишние параметры: ${*:7} (у сценария не больше трёх)"; exit 1; fi
                bat lan_server/s_lan.bat "$(cygpath -w "$3")" "$4" "$5" "$6"
                ;;
            *) echo "ОШИБКА: ./h sales lan|client"; exit 1 ;;
        esac
        ;;

    # сервер преподавателя в сети PMII: те же сценарии SALES, подключение по IP
    srv)
        export PGHOST=${SRV_HOST:-192.168.1.50}
        export PGPORT=${SRV_PORT:-5432}
        export PGUSER=${SRV_USER:-stud}
        export PGPASSWORD=${SRV_PASS:-12345}
        export PGDATABASE=sales
        export PGCONNECT_TIMEOUT=10
        # необязательный адрес сервера: [пользователь@]хост[:порт] (содержит . @ или :)
        if [[ "$2" == *[.@:]* ]]; then
            set_addr PG "$2"
            set -- "$1" "${@:3}"
        fi
        echo "Сервер: $PGHOST:$PGPORT, база $PGDATABASE, пользователь $PGUSER"
        check_cmd "./h srv" "${@:2}"
        case "$2" in
            ""|check) run lan_server/check_server.sql ;;
            v20|v22)
                need_task "$3"
                run "tasks/$2_task$3.sql" "$4" "$5" "$6"
                ;;
            all)
                run lan_server/check_server.sql
                for t in v20_task1 v20_task2 v22_task1 v22_task2; do
                    run "tasks/$t.sql"
                done
                ;;
            psql) psql ;;
            *) echo "ОШИБКА: ./h srv [check|all|psql|v20 N|v22 N [параметры]]"; exit 1 ;;
        esac
        ;;

    # ------------------------------ «Индексы и замеры» ------------------------------
    indexes)
        case "$2" in
            gen)      run big_db_indexes/add_data.sql "$3" ;;
            restore)  run big_db_indexes/restore_sales.sql ;;
            tbs)      run big_db_indexes/tablespace.sql "$3" ;;
            time)     need_variant "$3"; run big_db_indexes/time_current.sql "$3" "$4" ;;
            timing)   need_variant "$3"; run big_db_indexes/time_timing.sql "$3" "$4" ;;
            idx)      need_variant "$3"; run big_db_indexes/idx_names.sql "$3" ;;
            idx1)     need_variant "$3"; run big_db_indexes/idx_1.sql "$3" "$4" ;;
            idx0)     need_variant "$3"; run big_db_indexes/idx_0.sql "$3" ;;
            pk1)      need_variant "$3"; run big_db_indexes/create_ref0.sql "$3" ;;
            pk0)      need_variant "$3"; run big_db_indexes/create_ref1.sql "$3" ;;
            copy)     need_variant "$3"; run big_db_indexes/copy_ref.sql "$3" ;;
            explain)  need_variant "$3"; run big_db_indexes/explain.sql "$3" "$4" ;;
            measure)  need_variant "$3"; run big_db_indexes/measure.sql "$3" "$4"
                      cat "results/indexes_v$3_results.txt" ;;
            results)  need_variant "$3"; cat "results/indexes_v$3_results.txt" ;;
            def)      shift 2; indexes_def "$@" ;;
            *) echo "ОШИБКА: ./h indexes gen|restore|tbs|time|timing|idx|idx1|idx0|pk1|pk0|copy|explain|measure|results|def"; exit 1 ;;
        esac
        ;;

    catalog)
        case "$2" in
            install) RUN_STOP=1 run catalog/install.sql; exit $? ;;
            check) RUN_STOP=1 run catalog/check.sql; exit $? ;;
            *) echo "ОШИБКА: ./h catalog install|check"; exit 1 ;;
        esac
        ;;
    # ------------------------------ Резервное копирование ------------------------------
    backup)
        case "$2" in
            all)
                v=${3:-20}; need_variant "$v"
                [ -n "$4" ] && export BACKUP_WORK="$(cygpath -w "$4")"
                bat backup/run_all.bat "$v" 2>&1 | perl helper/fixenc.pl | tee "results/backup_v${v}_protocol.txt"
                ;;
            base)
                [ -n "$3" ] && export BACKUP_BASE="$3"
                bat backup/create_base.bat 2>&1 | perl helper/fixenc.pl
                ;;
            tasks)
                if [ -z "$3" ]; then echo "Использование: ./h backup tasks N [база] [20|22]"; exit 1; fi
                # необязательные параметры в любом порядке: 20|22 - сценарий, иначе - база
                db=""
                for a in "$4" "$5"; do
                    case "$a" in
                        '') ;;
                        20|22) export BACKUP_VARIANT="$a" ;;
                        *) if [ -n "$db" ]; then echo "ОШИБКА: две базы ($db, $a) - укажите базу и сценарий 20|22"; exit 1; fi
                           db="$a" ;;
                    esac
                done
                bat backup/tasks.bat "$3" "$db"
                ;;
            dump1|dump2)
                [ -n "$3" ] && export BACKUP_BASE="$3"
                bat "backup/dump-${2#dump}.bat"
                ;;
            dump3)
                [ -n "$4" ] && export BACKUP_BASE="$4"
                bat backup/dump-3.bat "$3"
                ;;
            dumpn)
                [ -n "$4" ] && export BACKUP_BASE="$4"
                bat backup/dump-n.bat "$3"
                ;;
            drop)
                [ -n "$3" ] && export BACKUP_BASE="$3"
                bat backup/drop.bat 2>&1 | perl helper/fixenc.pl
                exit "${PIPESTATUS[0]}"
                ;;
            restore)
                [ -n "$4" ] && export BACKUP_BASE="$4"
                bat backup/restore.bat "$3" 2>&1 | perl helper/fixenc.pl
                exit "${PIPESTATUS[0]}"
                ;;
            # проверка восстановления: восстановление базы из архива сценария, затем задача с параметрами
            def)
                need_variant "$3"
                BACKUP_DEF_NOTASK=1 bat backup/def_restore.bat "$3" 2>&1 | perl helper/fixenc.pl
                [ "${PIPESTATUS[0]}" = 0 ] || exit 1
                t=1; [ "$3" = 22 ] && t=2
                PGDATABASE=${BACKUP_BASE:-base} run "tasks/v$3_task$t.sql" "$4" "$5" "$6"
                ;;
            *) echo "ОШИБКА: ./h backup all|base|tasks|dump1|dump2|dump3|dumpn|drop|restore|def"; exit 1 ;;
        esac
        ;;

    sku)
        if [[ "$2" != install || -z "$3" || $# -ne 3 ]]; then
            echo "ОШИБКА: ./h sku install путь_к_DLL"
            exit 1
        fi
        RUN_STOP=1 run sku_extension/install.sql "$3"
        exit $?
        ;;
    # ------------------------------ Миграция ------------------------------
    migration)
        case "$2" in
            setup)
                for f in create_DB create_temp1 insert_temp1 select_from_temp1; do
                    bat migration/s_TCP.bat "migration\\SETUP\\$f"
                done
                ;;
            sel2)     bat migration/COPY/make_sel2.bat ;;
            createdb) bat migration/s_TCP.bat 'migration\COPY\create_DB' ;;
            copy)     bat migration/COPY/copy_to_MS_SQL.bat 2>&1 | perl helper/fixenc.pl ;;
            disp)     bat migration/COPY/disp.bat ;;
            v20|v22)
                need_task "$3"
                bat migration/s.bat "migration\\tasks\\$2_task$3.sql" "$4" "$5" "$6"
                ;;
            console)  bat migration/s0.bat ;;
            def)
                case "$3" in
                    20|22) file=def_z_all ;;
                    drop) file=def_z1_drop ;;
                    dump) file=def_z2_dump ;;
                    create) file=def_z3_create ;;
                    count) file=def_z3_count ;;
                    rollback)
                        need_variant "$4"
                        bat migration/def/def_snapshot.bat rollback "$4" 2>&1 | perl helper/fixenc.pl
                        exit "${PIPESTATUS[0]}"
                        ;;
                    restore) file=def_restore ;;
                    *) echo "ОШИБКА: ./h migration def 20|22|drop|dump|create|count|restore|rollback"; exit 1 ;;
                esac
                variant=${4:-20}
                [[ "$3" == 20 || "$3" == 22 ]] && variant=$3
                bat "migration/def/$file.bat" "$variant" 2>&1 | perl helper/fixenc.pl
                exit "${PIPESTATUS[0]}"
                ;;
            *) echo "ОШИБКА: ./h migration setup|sel2|createdb|copy|disp|v20|v22|console|def"; exit 1 ;;
        esac
        ;;

    # ------------------------------ Отчёты SQL Server ------------------------------
    sql_reports)
        case "$2" in
            rollback)
                bat migration/def/def_snapshot.bat rollback sql_reports 2>&1 | perl helper/fixenc.pl
                exit "${PIPESTATUS[0]}"
                ;;
            create) bat sql_server_reports/s.bat 'sql_server_reports\create_objects.sql' ;;
            1)      bat sql_server_reports/s.bat 'sql_server_reports\calculate1.sql' "$3" "$4" "$5" "$6" "$7" ;;
            2)      bat sql_server_reports/s.bat 'sql_server_reports\calculate2.sql' "$3" "$4" "$5" "$6" ;;
            def)
                need_variant "$3"
                bat sql_server_reports/def_bonus.bat "$3" 2>&1 | perl helper/fixenc.pl
                exit "${PIPESTATUS[0]}"
                ;;
            *) echo "ОШИБКА: ./h sql_reports create|1|2|def|rollback"; exit 1 ;;
        esac
        ;;

    # ------------------------------ Приложения ------------------------------
    clients)
        case "$2" in
            build) bat clients/dotnet/cs.bat "$3" 2>&1 | FIXENC_CP=cp866 perl helper/fixenc.pl ;;
            dotnet) shift 2; bat clients/dotnet/run.bat "$@" ;;
            python) shift 2; bat clients/python/run.bat "$@" ;;
            *) echo "ОШИБКА: ./h clients build|dotnet|python"; exit 1 ;;
        esac
        ;;

    psql) psql -X ;;

    *) echo "ОШИБКА: Неизвестная команда $1 (./h - список команд)"; exit 1 ;;
esac
