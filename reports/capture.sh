#!/bin/bash
# Сбор реального вывода сценариев для отчётов: reports/out/*.txt
# Запуск из корня проекта: bash reports/capture.sh [sales|indexes|migration|sql_reports|clients|help ...]
# «Индексы и замеры» требует объёмной таблицы ПРОДАЖА (./help indexes gen), задачи SALES и Миграция–Отчёты SQL Server - данных SALES (./help indexes restore)
cd "$(dirname "$0")/.." || exit 1
O=${CAPTURE_OUT:-reports/out}
mkdir -p "$O"

# команды выполняются сценарием help (PowerShell: help.cmd -> helper/help.ps1)
cap() {                 # cap <файл> <команда...>: вывод команды с строкой вызова
    local f="$1"; shift
    { echo "> ./help $*"
      powershell.exe -NoProfile -ExecutionPolicy Bypass -File helper/help.ps1 "$@" 2>&1
    } > "$O/$f.txt"
    echo "  $f"
}

want() { [ $# -eq 0 ] || [[ " $ARGS " == *" $1 "* ]]; }
ARGS="$*"

if [ -z "$ARGS" ] || want sales; then
    echo "SALES"
    cap sales_counts counts
    cap sales_goods_1 goods 1
    cap sales_goods_1p goods 1 01.01.2021 31.12.2022 мебель
    cap sales_goods_2 goods 2
    cap sales_goods_2p goods 2 2019 2023 пт
    cap sales_customers_1 customers 1
    cap sales_customers_1p customers 1 01.01.2020 31.12.2020 "ООО Турман"
    cap sales_customers_2 customers 2
    cap sales_customers_2p customers 2 2018 2022 зима
fi
if [ -z "$ARGS" ] || want migration; then
    echo "Миграция"
    cap migration_setup migration setup
    cap migration_createdb migration createdb
    cap migration_copy migration copy
    cap migration_disp migration disp
    for v in goods customers; do for t in 1 2; do cap "migration_${v}_$t" migration $v $t; done; done
    cap migration_categories_1p migration goods 1 01.01.2021 31.12.2022 мебель
    cap migration_customers_1p migration customers 1 01.01.2020 31.12.2020 "ООО Турман"
    iconv -f cp1251 -t utf-8 migration/COPY/cr_ТОВАР.txt > "$O/migration_cr_tovar.txt"
    iconv -f cp1251 -t utf-8 migration/COPY/cr_ПРОДАЖА.txt > "$O/migration_cr_prodazha.txt"
    head -5 migration/COPY/d_ПРОДАЖА.txt | iconv -f cp1251 -t utf-8 > "$O/migration_d_prodazha.txt"
fi
if [ -z "$ARGS" ] || want sql_reports; then
    echo "Отчёты SQL Server"
    cap sql_reports_create sql_reports create
    # сценарий goods
    cap sql_reports_boundary_1a sql_reports 1 01.01.2021 30.06.2021 8.5 10.5
    cap sql_reports_boundary_1b sql_reports 1 01.01.2021 30.06.2021 8.5 10.5 Андрей
    cap sql_reports_boundary_2a sql_reports 2 01.01.2021 30.06.2021 0.5
    cap sql_reports_boundary_2b sql_reports 2 01.01.2021 30.06.2021 0.5 плащ
    cap sql_reports_boundary_2c sql_reports 2 01.01.2022 31.03.2022 1 диван
    # сценарий customers
    cap sql_reports_invalid_1a sql_reports 1 01.07.2022 31.12.2022 7.5 12
    cap sql_reports_invalid_1b sql_reports 1 01.07.2022 31.12.2022 7.5 12 Ольга
    cap sql_reports_invalid_2a sql_reports 2 01.07.2022 31.12.2022 0.5
    cap sql_reports_invalid_2b sql_reports 2 01.07.2022 31.12.2022 0.5 шкаф
    cap sql_reports_invalid_2c sql_reports 2 01.01.2023 31.03.2023 0 костюм
    # проверка по эталону bonus3 (общая для сценариев)
    cap sql_reports_check sql_reports 1 01.01.2018 31.12.2024 10 10
fi
if [ -z "$ARGS" ] || want clients; then
    echo "Приложения"
    cap clients_build clients build
    cap clients_dotneta clients dotnet
    cap clients_dotnetb clients dotnet 01.01.2021 31.12.2021
    cap clients_dotnetc clients dotnet 01.07.2019 30.06.2023 мебель
    cap clients_pythona clients python
    cap clients_pythonb clients python 01.01.2022 31.12.2022
    cap clients_pythonc clients python 01.10.2021 31.01.2024 "ООО Турман"
fi
# руководство по сценарию (reports/make_help_doc.py): справка и проверка параметров,
# только команды без изменения данных
if [ -z "$ARGS" ] || want help; then
    echo "help"
    cap help_short short
    cap help_catalog short catalog
    cap help_menu17 17
    cap help_err_period goods 1 01.01.2023 01.01.2021
    cap help_err_date goods 1 31.02.2021 31.12.2021
    cap help_err_prov customers 1 01.07.2019 30.06.2023 "ООО Тур"
    cap help_err_profile indexes time missing
    cap help_err_extra indexes def products idx лишний
    cap help_err_cmd abc
fi
if want indexes; then
    echo "«Индексы и замеры»"
    cap indexes_gen indexes gen
    for v in products stores; do
        cap "indexes_time_$v" indexes time $v
        cap "indexes_timing_$v" indexes timing $v
        cap "indexes_idx_$v" indexes idx $v
        cap "indexes_idx1_$v" indexes idx1 $v btree
        cap "indexes_explain_$v" indexes explain $v 1
        cap "indexes_idx0_$v" indexes idx0 $v
        cap "indexes_pk0_$v" indexes pk0 $v
        cap "indexes_pk1_$v" indexes pk1 $v
    done
fi
