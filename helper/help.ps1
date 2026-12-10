# =====================================================================
#  help.ps1 - сценарии работы с торговой базой SALES
#  PowerShell-версия сценария h (та же логика, без Git Bash и perl).
#  Запуск из PowerShell или cmd в корне проекта: ./help <команда> [параметры]
#  (./help - это help.cmd, он вызывает этот файл с -ExecutionPolicy Bypass)
#  PostgreSQL - через psql, MS SQL Server (Миграция, Отчёты SQL Server) и сборка расширения C - через .bat
# =====================================================================
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root

if (-not $env:PGHOST)     { $env:PGHOST = 'localhost' }
if (-not $env:PGPORT)     { $env:PGPORT = '5432' }
if (-not $env:PGUSER)     { $env:PGUSER = 'postgres' }
if (-not $env:PGDATABASE) { $env:PGDATABASE = 'sales' }
$env:PGCLIENTENCODING = 'UTF8'

try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}
$Utf8 = New-Object System.Text.UTF8Encoding($false)
$Utf8Strict = New-Object System.Text.UTF8Encoding($false, $true)
$StdOut = [Console]::OpenStandardOutput()

# В консоль Windows пишем Unicode напрямую, при перенаправлении сохраняем UTF-8.
$NativeConsoleOutput = -not [Console]::IsOutputRedirected
if ($NativeConsoleOutput) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class SalesConsoleOutput {
    [DllImport("kernel32.dll")]
    private static extern IntPtr GetStdHandle(int id);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, ExactSpelling = true)]
    private static extern bool WriteConsoleW(IntPtr handle, string text, uint count,
                                             out uint written, IntPtr reserved);
    public static bool Write(string text) {
        uint written;
        return WriteConsoleW(GetStdHandle(-11), text, (uint)text.Length, out written, IntPtr.Zero)
            && written == text.Length;
    }
}
'@
}
function Write-DisplayBytes([byte[]]$bytes) {
    if ($NativeConsoleOutput -and [SalesConsoleOutput]::Write($Utf8.GetString($bytes))) { return }
    $StdOut.Write($bytes, 0, $bytes.Length)
    $StdOut.Flush()
}

function Say([string]$text) {
    Write-DisplayBytes ($Utf8.GetBytes($text + "`r`n"))
}

# аналог helper/fixenc.pl: строка в UTF-8 остаётся как есть; иначе корректные двухбайтовые
# последовательности UTF-8 сохраняются, остальные байты - в кодировке $cp (CP1251 / CP866)
function Fix-Line([byte[]]$b, $cp) {
    try { return $Utf8Strict.GetString($b) } catch {}
    $sb = New-Object System.Text.StringBuilder
    $i = 0
    while ($i -lt $b.Length) {
        $x = $b[$i]
        if ($x -lt 0x80) { [void]$sb.Append([char]$x); $i++ }
        elseif ($x -ge 0xC2 -and $x -le 0xDF -and $i + 1 -lt $b.Length -and
                $b[$i + 1] -ge 0x80 -and $b[$i + 1] -le 0xBF) {
            [void]$sb.Append($Utf8.GetString($b, $i, 2)); $i += 2
        }
        else { [void]$sb.Append($cp.GetString($b, $i, 1)); $i++ }
    }
    $sb.ToString()
}

# выполнить командную строку через cmd.exe (stderr вместе с stdout), передать $InputText
# на стандартный ввод; вывод - построчно: с исправлением кодировки ($Cp) или как есть
function Invoke-Raw {
    param([string]$CmdLine, [string]$InputText, [string]$Cp, [string]$Tee, [switch]$Quiet)
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $env:ComSpec
    $psi.Arguments = '/d /s /c "' + $CmdLine + ' 2>&1"'
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardInput = [bool]$InputText
    $p = [System.Diagnostics.Process]::Start($psi)
    if ($InputText) {
        $in = $Utf8.GetBytes($InputText)
        $p.StandardInput.BaseStream.Write($in, 0, $in.Length)
        $p.StandardInput.Close()
    }
    $enc = if ($Cp) { [Text.Encoding]::GetEncoding([int]($Cp -replace '\D')) } else { $null }
    $teeFile = if ($Tee) { [IO.File]::Create((Join-Path $Root $Tee)) } else { $null }
    $emit = {
        param([byte[]]$bytes)
        if ($enc) { $bytes = $Utf8.GetBytes((Fix-Line $bytes $enc)) }
        if (-not $Quiet) { Write-DisplayBytes $bytes }
        if ($teeFile) { $teeFile.Write($bytes, 0, $bytes.Length) }
    }
    $src = $p.StandardOutput.BaseStream
    $buf = New-Object byte[] 65536
    $line = New-Object System.IO.MemoryStream
    while (($n = $src.Read($buf, 0, $buf.Length)) -gt 0) {
        $start = 0
        while ($start -lt $n) {
            $nl = [Array]::IndexOf($buf, [byte]10, $start, $n - $start)
            if ($nl -lt 0) { $line.Write($buf, $start, $n - $start); break }
            $line.Write($buf, $start, $nl - $start + 1)
            & $emit $line.ToArray()
            $line.SetLength(0)
            $start = $nl + 1
        }
    }
    if ($line.Length) { & $emit $line.ToArray() }
    $p.WaitForExit()
    $script:ExitCode = $p.ExitCode
    if ($teeFile) { $teeFile.Close() }
}

# аргумент для командной строки cmd: всегда в кавычках (пустой аргумент сохраняется)
function Q([string]$a) { '"' + $a + '"' }

# psql-сценарий с параметрами arg1..arg3 (как s.bat): параметры передаются через stdin
# командами \set, т.к. psql под Windows получает argv в CP1251 и кириллица в -v ломается.
# Служебные сообщения psql приходят в CP1251 и приводятся к UTF-8 (Fix-Line).
# -Stop - с ON_ERROR_STOP: при ошибке psql останавливается, код - в $script:ExitCode
function Run([string]$file, [string]$a1, [string]$a2, [string]$a3, [string]$a4, [string]$a5,
             [switch]$Quiet, [switch]$Stop) {
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) {
        Say "ОШИБКА: Файл $file не найден"
        exit 1
    }
    if (-not $Quiet) { Say ">>> Файл: $file" }
    $text = if ($Stop) { "\set ON_ERROR_STOP on`n" } else { '' }
    $i = 1
    foreach ($a in @($a1, $a2, $a3, $a4, $a5)) {
        $text += "\set arg$i '" + ($a -replace "'", "''") + "'`n"
        $i++
    }
    $text += "\i '" + ($file -replace '\\', '/') + "'`n"
    Invoke-Raw 'psql.exe -q -X -P pager=off -P "null=<null>" -f -' $text 'cp1251' -Quiet:$Quiet
}

# psql-сценарий в системной базе postgres (как s1.bat)
function Run-Pg([string]$file) {
    Say ">>> Файл: $file (база postgres)"
    $db = $env:PGDATABASE
    $env:PGDATABASE = 'postgres'
    Invoke-Raw ('psql.exe -q -X -P pager=off -f ' + (Q $file)) $null 'cp1251'
    $env:PGDATABASE = $db
}

# командный файл Windows: полный путь в формате Windows (с относительным путём в кавычках
# cmd неверно вычисляет %~dp0 после cd внутри .bat), параметры как есть
function Bat([string]$file, [string[]]$params, [string]$Cp, [string]$Tee) {
    Say ">>> Файл: $file"
    $line = Q (Join-Path $Root ($file -replace '/', '\'))
    foreach ($a in $params) { $line += ' ' + (Q $a) }
    Invoke-Raw $line $null $Cp $Tee
}

# адрес сервера [пользователь@]хост[:порт] -> переменные окружения ${prefix}HOST, PORT, USER
function Set-Addr([string]$prefix, [string]$addr) {
    if ($addr -match '^(.+?)@(.+)$') { Set-Item "env:$($prefix)USER" $Matches[1]; $addr = $Matches[2] }
    if ($addr -match '^(.+):(\d+)$') { Set-Item "env:$($prefix)PORT" $Matches[2]; $addr = $Matches[1] }
    Set-Item "env:$($prefix)HOST" $addr
}

function Need-Profile([string]$v, [string[]]$Allowed) {
    if ($v -cnotin $Allowed) {
        Say ("ОШИБКА: допустимые профили: " + ($Allowed -join ', '))
        exit 1
    }
}

function Need-Task([string]$t) {
    if ($t -ne '1' -and $t -ne '2') {
        Say 'ОШИБКА: Укажите номер задания 1 или 2'
        exit 1
    }
}

# ---------------- проверка параметров (helper/args.txt, helper/menu.txt) ----------------
# Param-Error тип значение - текст ошибки формата (пусто - значение подходит); типы - helper/args.txt
function Param-Error([string]$type, [string]$v) {
    $d = [datetime]::MinValue
    if ($type -eq 'profile' -and $v -cnotmatch '^(products|stores|suppliers|category|single|multipart|categories|customers|boundary|invalid)$') { return 'неизвестный профиль' }
    elseif ($type -eq 'int') { if ($v -cnotmatch '^[1-9][0-9]*$') { return 'нужно целое число больше 0' } }
    elseif ($type -eq 'n')   { if ($v -cnotmatch '^[0-9]+$') { return 'нужно целое число (0 и больше)' } }
    elseif ($type.EndsWith('#')) { if ($v -cnotmatch '^[0-9]+$') { return 'нужен код - целое число' } }
    elseif ($type -in 'num', 'signednum') {
        $pattern = if ($type -eq 'signednum') { '^-?[0-9]+(\.[0-9]+)?$' } else { '^[0-9]+(\.[0-9]+)?$' }
        if ($v -cnotmatch $pattern) { return 'нужно число, дробная часть через точку (например 8.5)' }
    }
    elseif ($type -eq 'year') { if ($v -cnotmatch '^(19|20)[0-9]{2}$') { return 'нужен год ГГГГ (например 2019)' } }
    elseif ($type -eq 'date') {
        if (-not [datetime]::TryParseExact($v, 'dd.MM.yyyy', [Globalization.CultureInfo]::InvariantCulture,
                                           [Globalization.DateTimeStyles]::None, [ref]$d)) {
            return 'нужна дата ДД.ММ.ГГГГ (например 01.07.2019)'
        }
    }
    elseif ($type -eq 'dow') {
        if ($v -cnotin 'пн', 'вт', 'ср', 'чт', 'пт', 'сб', 'вс') { return 'нужен день недели: пн вт ср чт пт сб вс' }
    }
    elseif ($type -eq 'season') {
        if ($v -cnotin 'зима', 'весна', 'лето', 'осень') { return 'нужно время года: зима весна лето осень' }
    }
    elseif ($type -eq 'idx')  { if ($v -cnotin 'btree', 'hash') { return 'нужен тип индекса btree или hash' } }
    elseif ($type -eq 'one')  { if ($v -cne '1') { return 'допустимо только 1 (с условием WHERE)' } }
    elseif ($type -eq 'size') {
        if ($v -cnotmatch '^[1-9][0-9]*[kKmMgG]?$') { return 'нужен размер тома: число с k, m или g (например 8k)' }
    }
    elseif ($type -eq 'cs') {
        if (-not ($v.EndsWith('.cs') -and ((Test-Path -LiteralPath "clients/dotnet/$v" -PathType Leaf) -or
                                           (Test-Path -LiteralPath $v -PathType Leaf)))) {
            return 'нужен существующий файл .cs (в clients/dotnet)'
        }
    }
    ''
}

# ключ сравнения начала и конца периода: дата ДД.ММ.ГГГГ -> ГГГГММДД, год - как есть
function Period-Key([string]$type, [string]$v) {
    if ($type -eq 'date') { $v.Substring(6, 4) + $v.Substring(3, 2) + $v.Substring(0, 2) } else { $v }
}

# Приложения проверяет только справочник, который нужен выбранному сценарию.
function Check-clientsFilter([string]$type, [string]$value) {
    $query = if ($type -eq 'cat') {
        'SELECT DISTINCT наименование FROM dbo.КАТЕГОРИЯ WHERE наименование IS NOT NULL ORDER BY наименование'
    } else {
        'SELECT DISTINCT название FROM dbo.ПОСТАВЩИК WHERE название IS NOT NULL ORDER BY название'
    }
    $server = if ($env:CLIENTS_SERVER) { $env:CLIENTS_SERVER } else { '(localdb)\MSSQLLocalDB' }
    $settings = New-Object System.Data.SqlClient.SqlConnectionStringBuilder
    $settings['Data Source'] = $server
    $settings['Initial Catalog'] = 'SALES'
    $settings['Integrated Security'] = $true
    $connection = New-Object System.Data.SqlClient.SqlConnection($settings.ConnectionString)
    try {
        $connection.Open()
        $command = $connection.CreateCommand()
        $command.CommandText = $query
        $reader = $command.ExecuteReader()
        $values = while ($reader.Read()) { $reader.GetString(0) }
    }
    catch {
        Say "ОШИБКА проверки параметра в SALES: $($_.Exception.GetBaseException().Message)"
        exit 1
    }
    finally { $connection.Dispose() }
    if ($value.Trim() -notin $values) {
        $label = if ($type -eq 'cat') { 'Категория' } else { 'Поставщик' }
        Say "ОШИБКА: $label «$value» отсутствует в SALES."
        Say "Допустимые значения: $($values -join ', ')"
        exit 1
    }
}

# Check-Params команда обязательных "типы" "использование" "пример" параметры
# Число и формат параметров, порядок дат/годов; значения из базы - helper/check_db.sql
# (PostgreSQL) или migration/check_db.sql (MS SQL Server, команды migration, sql_reports, clients).
# При ошибке - сообщение, использование и выход с кодом 1
function Check-Params([string]$cmd, [int]$req, [string]$types, [string]$usage, [string]$ex, [string[]]$params) {
    $t = @($types -split ' ' | Where-Object { $_ })
    $params = if ($null -eq $params) { @() } else { @($params | ForEach-Object { [string]$_ }) }
    $given = @($params | Where-Object { $_ }).Count
    $err = ''
    $db = @()
    if ($params.Count -gt $t.Count) {
        $err = 'лишние параметры: ' + ($params[$t.Count..($params.Count - 1)] -join ' ')
    }
    elseif ($given -lt $req) { $err = "не хватает параметров (обязательных: $req)" }
    $prev = ''; $pv = ''
    for ($i = 0; -not $err -and $i -lt $params.Count; $i++) {
        $v = $params[$i]
        if ($v) {
            $e = Param-Error $t[$i] $v
            if ($e) { $err = "параметр $($i + 1) «$v»: $e"; break }
            # две даты или два года подряд: первый не позже второго
            if ($t[$i] -eq $prev -and $pv -and $prev -in 'date', 'year' -and
                [string]::CompareOrdinal((Period-Key $prev $pv), (Period-Key $prev $v)) -gt 0) {
                $err = "начало периода $pv позже конца $v"; break
            }
            if ($t[$i] -in 'cat', 'cat~', 'prov', 'prov#', 'goods', 'goods#', 'client#', 'surname', 'emp', 'emp#', 'district#') {
                $db += $t[$i], $v
            }
        }
        $prev = $t[$i]; $pv = $v
    }
    if ($err) {
        Say "ОШИБКА: $err"
        if ($usage) { Say "Использование: $cmd $usage" } else { Say "Использование: $cmd" }
        if ($ex) { Say "Пример:        $cmd $ex" }
        exit 1
    }
    if ($db.Count -eq 0) { return }
    if ($cmd -match ' clients ') {
        Check-clientsFilter $db[0] $db[1]
        return
    }
    $db += @('', '', '', '')
    # Миграция–Отчёты SQL Server работают с MS SQL Server - значения проверяются там (данные могут отличаться)
    if ($cmd -match ' lr[67] ') {
        Say '>>> Файл: migration/check_db.sql (MS SQL Server)'
        $line = (Q (Join-Path $Root 'migration\s.bat')) + ' ' + (Q (Join-Path $Root 'migration\check_db.sql'))
        foreach ($a in $db[0..3]) { $line += ' ' + (Q $a) }
        Invoke-Raw $line $null
    }
    else { Run 'helper/check_db.sql' $db[0] $db[1] $db[2] $db[3] -Stop }
    if ($script:ExitCode -eq 3) { exit 1 }
    if ($script:ExitCode -ne 0) { Say 'ВНИМАНИЕ: значения параметров не проверены по базе (нет подключения)' }
}

# Check-Cmd префикс слова: строка helper/args.txt по первым 3, 2 или 1 словам
# (префикс - для подсказки: "./help" или "./help srv"); команда без строки не проверяется
function Check-Cmd([string]$pre, [string[]]$words) {
    $words = @($words | ForEach-Object { [string]$_ })
    $lines = @([IO.File]::ReadAllLines((Join-Path $Root 'helper/args.txt'), $Utf8) |
               Where-Object { $_ -and -not $_.StartsWith('#') })
    foreach ($n in 3, 2, 1) {
        if ($words.Count -lt $n) { continue }
        $key = $words[0..($n - 1)] -join ' '
        foreach ($l in $lines) {
            $f = $l.Split([char[]]'|', 4) + @('', '', '')
            if ($f[0] -cne $key) { continue }
            Check-Params "$pre $key" ([int]$f[1]) $f[2] $f[3] '' @($words | Select-Object -Skip $n)
            return
        }
    }
}

function Show-Text([string]$file) {
    $b = [IO.File]::ReadAllBytes((Join-Path $Root $file))
    $StdOut.Write($b, 0, $b.Length)
}

# команды-аналоги TAXI-db: таблица helper/menu.txt (код|файл|параметры|обязательных|описание|пример|типы)
$MenuFile = 'helper/menu.txt'
function Read-Menu {
    [IO.File]::ReadAllLines((Join-Path $Root $MenuFile), $Utf8) |
        Where-Object { $_ -and -not $_.StartsWith('#') }
}

# дерево файлов проекта (аналог tree /f, но в UTF-8 - кириллица в именах выводится верно):
# внутри папки сначала файлы, затем подпапки, порядок - по кодам символов (как в ./h tree);
# $Tracked - файлы git (режим git), пусто - все файлы, кроме папки .git
$TreeCount = @{ dirs = 0; files = 0 }
function Show-Tree([string]$rel, [string]$prefix, $Tracked) {
    $path = if ($rel) { Join-Path $Root $rel } else { $Root }
    $files = @(); $dirs = @()
    foreach ($e in Get-ChildItem -LiteralPath $path -Force) {
        if ($e.Name -eq '.git') { continue }
        $r = if ($rel) { "$rel/$($e.Name)" } else { $e.Name }
        if ($e.PSIsContainer) {
            if ($Tracked -and -not ($Tracked.Keys | Where-Object { $_.StartsWith("$r/") } | Select-Object -First 1)) { continue }
            $dirs += $e.Name
        }
        else {
            if ($Tracked -and -not $Tracked.ContainsKey($r)) { continue }
            $files += $e.Name
        }
    }
    $files = [string[]]$files; [Array]::Sort($files, [StringComparer]::Ordinal)
    $dirs = [string[]]$dirs; [Array]::Sort($dirs, [StringComparer]::Ordinal)
    $bar = if ($dirs.Count) { '│   ' } else { '    ' }
    foreach ($f in $files) { Say ($prefix + $bar + $f); $script:TreeCount.files++ }
    if ($files.Count) { Say ($prefix + $bar).TrimEnd() }
    for ($i = 0; $i -lt $dirs.Count; $i++) {
        $last = $i -eq $dirs.Count - 1
        Say ($prefix + $(if ($last) { '└───' } else { '├───' }) + $dirs[$i])
        $script:TreeCount.dirs++
        $sub = if ($rel) { "$rel/$($dirs[$i])" } else { $dirs[$i] }
        Show-Tree $sub ($prefix + $(if ($last) { '    ' } else { '│   ' })) $Tracked
    }
}

function Show-Menu([switch]$NoExample) {
    foreach ($l in Read-Menu) {
        if ($l.StartsWith('== ')) {
            Say ''
            Say ('================== БАЗА SALES: ' + $l.Substring(3) + ' ==================')
            continue
        }
        $f = $l.Split('|')
        $cmd = "./help $($f[0])"
        if ($f[2]) { $cmd += " $($f[2])" }
        Say ('  {0,-36} - {1}  [{2}]' -f $cmd, $f[4], $f[1])
        if (-not $NoExample -and $f.Count -gt 5 -and $f[5]) { Say ('  {0,-36}   пример: ./help {1} {2}' -f '', $f[0], $f[5]) }
    }
}

$SalesReports = @{
    'supply-by-category' = @('goods', '1')
    'sales-by-weekday' = @('goods', '2')
    'revenue-by-supplier' = @('customers', '1')
    'spending-by-season' = @('customers', '2')
}
$Argv = @($args)
if ($Argv.Count -and $SalesReports.ContainsKey([string]$Argv[0])) {
    $Argv = $SalesReports[[string]$Argv[0]] + @($Argv | Select-Object -Skip 1)
}
$A = $Argv + @('', '', '', '', '', '', '', '') | ForEach-Object { [string]$_ }

# справка по блокам: $Help.<блок> - один раздел (./help short <блок>), ./help - все разделы;
# блок taxi - таблица helper/menu.txt (Show-Menu)
$Help = [ordered]@{}
$Help.sales = @'
================== SALES: БАЗА И ЗАДАНИЯ ==================
  ./help db              - загрузить SALES в пустую базу  [DATA/bootstrap.sql]
  ./help counts          - количество строк в таблицах  [helper/counts.sql]
  ./help supply-by-category [дата1 дата2 [категория]]  - объём поставок по категории и кварталу  [tasks/goods_task1.sql]
                                         пример: ./help supply-by-category 01.01.2021 31.12.2022 мебель
  ./help sales-by-weekday [год1 год2 [день недели]]  - продажи (шт) по дню недели и району  [tasks/goods_task2.sql]
                                         пример: ./help sales-by-weekday 2019 2023 пн
  ./help revenue-by-supplier [дата1 дата2 [поставщик]]  - выручка по поставщику и декаде  [tasks/customers_task1.sql]
                                         пример: ./help revenue-by-supplier 01.07.2019 30.06.2023 "ООО Турман"
  ./help spending-by-season [год1 год2 [время года]]   - затраты клиентов по сезону и полу  [tasks/customers_task2.sql]
                                         пример: ./help spending-by-season 2018 2022 зима
  ./help all             - все 4 задания с параметрами по умолчанию  [tasks/*.sql]
  ./help sales lan         - настроить pg_hba.conf и брандмауэр для сети (от администратора)  [lan_server/setup_lan.ps1]
  ./help sales client [адрес] сценарий [a1 a2 a3] - сценарий через s_lan.bat на сервере в сети (по умолч. postgres@192.168.0.102:5432)  [lan_server/s_lan.bat]
                                         пример: ./help sales client 192.168.0.102 tasks/goods_task1.sql 01.01.2021 31.12.2022 мебель
                                                 ./help sales client postgres@192.168.0.102:5432 tasks/customers_task1.sql 01.07.2019 30.06.2023 "ООО Турман"
  ./help srv [адрес] [check]   - сервер в сети PMII (по умолч. stud@192.168.1.50:5432): подключение и таблицы  [lan_server/check_server.sql]
                                         пример: ./help srv 192.168.1.50 check
  ./help srv [адрес] goods|customers 1|2 [параметры] - задание сценария на сервере в сети  [tasks/{goods,customers}_taskN.sql]
                                         пример: ./help srv 192.168.1.50 goods 1 01.01.2021 31.12.2022 мебель
                                                 ./help srv stud@192.168.1.50:5432 customers 2 2018 2022 зима
  ./help srv [адрес] all       - проверка и все 4 задания на сервере; ./help srv [адрес] psql - консоль
  (адрес - [пользователь@]хост[:порт]; пароль - $env:SRV_PASS или pgpass.conf)
'@
$Help.indexes = @'
================== ПРОИЗВОДИТЕЛЬНОСТЬ: ОБЪЁМНАЯ БД, ИНДЕКСЫ, EXPLAIN, СРАВНЕНИЕ ПЛАНОВ ==================
  ./help indexes gen [N]           - ПРОДАЖА: N псевдослучайных записей (по умолч. 2 000 000)  [big_db_indexes/add_data.sql]
                                         пример: ./help indexes gen 2000000
  ./help indexes restore           - вернуть 1000 записей ПРОДАЖА из исходного набора SALES  [big_db_indexes/restore_sales.sql]
  ./help indexes tbs [каталог]     - вынести ПРОДАЖА в табличное пространство (D:/PG_TBS)  [big_db_indexes/tablespace.sql]
                                         пример: ./help indexes tbs D:/PG_TBS
  ./help indexes time products|stores [замеров]   - время запроса (*) по CURRENT_TIME (по умолч. 5 замеров)  [big_db_indexes/time_current.sql, запрос big_db_indexes/{products,stores}_query.sql]
                                         пример: ./help indexes time products 5      ./help indexes time stores 10
  ./help indexes timing products|stores [замеров] - время запроса (*) по \timing on (по умолч. 5 замеров)  [big_db_indexes/time_timing.sql, запрос big_db_indexes/{products,stores}_query.sql]
                                         пример: ./help indexes timing products 5    ./help indexes timing stores 10
  ./help indexes idx products|stores         - индексы ПРОДАЖА и таблицы-справочника  [big_db_indexes/idx_names.sql]
                                         пример: ./help indexes idx products      ./help indexes idx stores
  ./help indexes idx1 products|stores [btree|hash] - создать индекс ПРОДАЖА по полю-ссылке (по умолч. btree)  [big_db_indexes/idx_1.sql]
                                         пример: ./help indexes idx1 products btree      ./help indexes idx1 stores hash
  ./help indexes idx0 products|stores        - удалить индекс ПРОДАЖА по полю-ссылке  [big_db_indexes/idx_0.sql]
                                         пример: ./help indexes idx0 products      ./help indexes idx0 stores
  ./help indexes pk1 products|stores         - справочник с PRIMARY KEY  [big_db_indexes/create_ref0.sql]
                                         пример: ./help indexes pk1 products      ./help indexes pk1 stores
  ./help indexes pk0 products|stores         - справочник без PRIMARY KEY  [big_db_indexes/create_ref1.sql]
                                         пример: ./help indexes pk0 products      ./help indexes pk0 stores
  ./help indexes copy products|stores        - перезагрузить справочник из DATA/SOURCE  [big_db_indexes/copy_ref.sql]
                                         пример: ./help indexes copy products      ./help indexes copy stores
  ./help indexes explain products|stores [1] - EXPLAIN / EXPLAIN ANALYZE (1 - с WHERE)  [big_db_indexes/explain.sql, запрос big_db_indexes/{products,stores}_config.sql]
                                         пример: ./help indexes explain products 1      ./help indexes explain stores
  ./help indexes measure products|stores [прогонов] - протокол замеров (по умолч. 3 прогона) -> results/indexes_{products,stores}_results.txt  [big_db_indexes/measure.sql, запросы big_db_indexes/{products,stores}_config.sql]
                                         пример: ./help indexes measure products 3      ./help indexes measure stores 5
  ./help indexes results products|stores     - показать протокол замеров  [results/indexes_{products,stores}_results.txt]
                                         пример: ./help indexes results products      ./help indexes results stores
  (запрос (*) и настройки сценария: big_db_indexes/{products,stores}_query.sql, big_db_indexes/{products,stores}_config.sql, big_db_indexes/config.sql)
  --- сравнение планов запросов: индексы и время запроса сценария (big_db_indexes/def_*.sql) ---
  ./help indexes def suppliers [all] ["поставщик1" "поставщик2"] - suppliers: задания 1-3 подряд  [big_db_indexes/def_z_all.sql, запрос big_db_indexes/def_{suppliers,category}_query.sql]
                                         пример: ./help indexes def suppliers all "ООО Турман" "ЧП Загорье"
  ./help indexes def category [all] [категория]  - category: задания 1-3 подряд  [big_db_indexes/def_z_all.sql, запрос big_db_indexes/def_{suppliers,category}_query.sql]
                                         пример: ./help indexes def category all мебель
  ./help indexes def suppliers|category 1 [параметры] - 1) запрос сценария и результат  [big_db_indexes/def_z1_query.sql, запрос big_db_indexes/def_{suppliers,category}_query.sql]
                                         пример: ./help indexes def suppliers 1 "ООО Турман" "ЧП Загорье"      ./help indexes def category 1 мебель
  ./help indexes def suppliers|category 2 [параметры] - 2) suppliers без индексов (показ: индексов 0, в плане не используются), category с индексом ПРОДАЖА(товар) btree: 5 замеров в мс, минимум, EXPLAIN ANALYZE  [big_db_indexes/def_z2_noidx.sql, запрос big_db_indexes/def_{suppliers,category}_query.sql]
                                         пример: ./help indexes def suppliers 2 "ООО Турман" "ЧП Загорье"      ./help indexes def category 2 мебель
  ./help indexes def suppliers|category 3 [параметры] - 3) индексы сценария, 5 замеров в мс, минимум, EXPLAIN ANALYZE, использование индексов в плане  [big_db_indexes/def_z3_idx.sql, запрос big_db_indexes/def_{suppliers,category}_query.sql]
                                         пример: ./help indexes def suppliers 3 "ООО Турман" "ЧП Загорье"      ./help indexes def category 3 мебель
  ./help indexes def suppliers|category idx         - индексы таблиц запроса сценария  [big_db_indexes/def_show_idx.sql]
                                         пример: ./help indexes def suppliers idx      ./help indexes def category idx
  ./help indexes def suppliers|category idx_drop    - удалить индексы задания 3 своего сценария (defsuppliers_* / defcategory_*), остальные и PRIMARY KEY не трогаются  [big_db_indexes/def_idx_drop.sql]
                                         пример: ./help indexes def suppliers idx_drop      ./help indexes def category idx_drop
  ./help indexes def suppliers|category idx_add     - создать индексы задания 3 своего сценария (defsuppliers_* / defcategory_*) без замеров  [big_db_indexes/def_idx_add.sql]
                                         пример: ./help indexes def suppliers idx_add      ./help indexes def category idx_add
  ./help indexes def restore           - удалить индексы защиты, вернуть PRIMARY KEY  [big_db_indexes/def_restore.sql]
  (нужна объёмная ПРОДАЖА: ./help indexes gen; products по умолч. "ООО Турман" "ЧП Загорье", stores - мебель)
  (параметры проверяются до запуска: поставщики - из ПОСТАВЩИК и разные, категория - из КАТЕГОРИЯ; при ошибке - список допустимых)
'@
$Help.catalog = @'
  ./help catalog install   - создать торговый каталог
  ./help catalog check     - проверить ограничения каталога с откатом
'@
$Help.backup = @'
================== Резервное копирование: РЕЗЕРВНОЕ КОПИРОВАНИЕ ==================
  ./help backup all [single|multipart [каталог]] - пп. 1-10 целиком -> results/backup_{single,multipart}_protocol.txt  [backup/run_all.bat]
                                         пример: ./help backup all single      ./help backup all multipart D:/BACKUP_WORK
  ./help backup base [база]       - создать базу (по умолч. base) из данных SALES  [backup/create_base.bat]
                                         пример: ./help backup base base
  ./help backup tasks N [база] [single|multipart] - контрольные задачи сценария -> taskN-01..03  [backup/tasks.bat]
                                         пример: ./help backup tasks 0 base single      ./help backup tasks 0 base multipart
  ./help backup dump1|dump2 [база] - pg_dump в файл / rar  [backup/dump-1.bat, dump-2.bat]
                                         пример: ./help backup dump1 base      ./help backup dump2 base
  ./help backup dump3 [том [база]] - pg_dump в многотомный rar (размер тома, по умолч. 8k)  [backup/dump-3.bat]
                                         пример: ./help backup dump3 10k base
  ./help backup dumpn N [база]  - pg_dump в rar ровно из N томов (N=1 - однотомный base_rar.rar)  [backup/dump-n.bat]
                                         пример: ./help backup dumpn 3      ./help backup dumpn 1 base
  --- проверка восстановления: удалить базу и восстановить из архива, задача сценария (backup/def_restore.bat) ---
  ./help backup drop [база]     - удалить базу (по умолч. base): DROP DATABASE ... WITH (FORCE)  [backup/drop.bat]
                                         пример: ./help backup drop      ./help backup drop base
  ./help backup restore N [база] - восстановить базу из N-томного rar-архива (N - любое): N=1 - base_rar.rar, N>=2 - base_rarM.part1..N.rar; нет архива из N томов - имеющийся перепаковывается  [backup/restore.bat]
                                         пример: ./help backup restore 1      ./help backup restore 3      ./help backup restore 7
  ./help backup def single [дата1 дата2 [категория]] - single: DROP base, восстановление из однотомного base_rar.rar, задача 1  [backup/def_restore.bat, tasks/goods_task1.sql]
                                         пример: ./help backup def single      ./help backup def single 21.08.2020 20.08.2023 мебель
  ./help backup def multipart [год1 год2 [время года]] - multipart: DROP base, восстановление из многотомного base_rarM.part*.rar, задача 2  [backup/def_restore.bat, tasks/customers_task2.sql]
                                         пример: ./help backup def multipart      ./help backup def multipart 2018 2022 зима
  (каталог копий по умолч. backup/work; база по умолч. base, настройки - backup/config.bat)
'@
$Help.sku = @'
  ./help sku install путь_к_DLL  - подключить нормализацию артикула на C
'@

$Help.migration = @'
================== Миграция: КОПИРОВАНИЕ В MS SQL SERVER ==================
  ./help migration setup             - проверка сервера (база NEW1, таблица temp1)  [migration/s_TCP.bat + migration/SETUP/*]
  ./help migration sel2              - собрать фильтр sel2.exe  [migration/COPY/make_sel2.bat]
  ./help migration createdb          - создать базу SALES в MS SQL Server  [migration/COPY/create_DB]
  ./help migration copy              - скопировать все таблицы sales из PostgreSQL  [migration/COPY/copy_to_MS_SQL.bat]
  ./help migration disp              - проверить скопированные таблицы  [migration/COPY/disp.bat]
  ./help migration goods|customers 1|2 [параметры] - задания сценария в MS SQL Server (параметры - как ./help goods|customers)  [migration/tasks/{goods,customers}_taskN.sql]
                                         пример: ./help migration goods 1 21.08.2020 20.08.2023 мебель      ./help migration goods 2 2019 2023 пн
                                                 ./help migration customers 1 01.07.2019 30.06.2023 "ООО Турман"      ./help migration customers 2 2018 2022 зима
  ./help migration console           - консоль sqlcmd  [migration/s0.bat]
  ./help migration def categories|customers   - выполнить все этапы (categories: КАТЕГОРИЯ, customers: КЛИЕНТ)  [migration/def/def_z_all.bat]
  ./help migration def drop [categories|customers] - удалить таблицу сценария в MS SQL Server  [migration/def/def_z1_drop.bat]
  ./help migration def dump [categories|customers] - выгрузить структуру и данные из PostgreSQL с актом времени  [migration/def/def_z2_dump.bat]
  ./help migration def create [categories|customers] - создать и заполнить таблицу, вывести данные и число строк  [migration/def/def_z3_create.bat]
  ./help migration def count [categories|customers] - показать число строк в PostgreSQL и MS SQL Server  [migration/def/def_z3_count.bat]
  ./help migration def rollback categories|customers - восстановить SALES из копии перед удалением  [migration/def/def_snapshot.bat]
  ./help migration def restore - перекопировать все таблицы из PostgreSQL в MS SQL Server  [migration/def/def_restore.bat]
'@
$Help.sql_reports = @'
================== Отчёты SQL Server: ПРЕДСТАВЛЕНИЯ И ФУНКЦИИ MS SQL SERVER ==================
  ./help sql_reports rollback          - восстановить SALES из копии перед sql_reports create  [migration/def/def_snapshot.bat]
  ./help sql_reports create            - создать представления и функции  [sql_server_reports/create_objects.sql]
  ./help sql_reports 1 [D1 D2 P M [N]] - премия сотрудников (N - имя сотрудника)  [sql_server_reports/calculate1.sql]
                                         пример: ./help sql_reports 1 01.01.2021 30.06.2021 8.5 10.5 Андрей
  ./help sql_reports 2 [D1 D2 alpha [G]] - затраты на хранение (G - товар)  [sql_server_reports/calculate2.sql]
                                         пример: ./help sql_reports 2 01.01.2021 30.06.2021 0.5 плащ
  ./help sql_reports def boundary|invalid         - boundary: граничные значения P и M; invalid: ошибки при отрицательных P и M  [sql_server_reports/def_bonus.bat]
'@
$Help.clients = @'
================== Приложения: ПРОГРАММЫ С ДАННЫМИ MS SQL SERVER ==================
  ./help clients build [файл.cs]   - компиляция программы C# (по умолч. SalesReport.cs)  [clients/dotnet/cs.bat]
                                         пример: ./help clients build SalesReport.cs
  ./help clients dotnet [D1 D2 [категория]] - C#: продажи (шт) по категории и кварталу  [clients/dotnet/run.bat]
                                         пример: ./help clients dotnet 01.07.2019 30.06.2023 мебель
  ./help clients python [D1 D2 [поставщик]] - Python: затраты клиентов по поставщику и декаде  [clients/python/run.bat]
                                         пример: ./help clients python 01.10.2021 31.01.2024 "ООО Турман"
'@
$Help.sql = @'
================== ЗАПУСК SQL-ФАЙЛОВ ==================
  ./help файл.sql [a1 .. a5]   - выполнить любой psql-сценарий с параметрами arg1..arg5
  ./help psql                  - консоль psql (база sales)
  ./help tree [all|git] [папка] - дерево файлов проекта (как tree /f, кириллица в UTF-8): all - все файлы, кроме .git (по умолч.), git - только файлы git
                                         пример: ./help tree      ./help tree git      ./help tree all catalog
'@

# ./help short - список блоков справки и команды для вывода каждого из них
function Show-Short {
    Say @'
=============================================
  SALES: КРАТКАЯ СПРАВКА
=============================================
  Справка по отдельным разделам:
  ./help short sales       - SALES: загрузка данных, отчёты и сетевой доступ
  ./help short indexes       - Индексы и замеры: объёмная БД, индексы, EXPLAIN и сравнение планов запросов (indexes ..., indexes def ...)
  ./help short catalog   - упаковки и точный пересчёт единиц
  ./help short backup       - Резервное копирование и проверка восстановления
  ./help short sku       - нормализация артикулов на C
  ./help short migration       - Перенос SALES в SQL Server и сверка результатов
  ./help short sql_reports       - Премии сотрудников и стоимость хранения в SQL Server
  ./help short clients       - Приложения: программы с данными MS SQL Server (clients ...)
  ./help short taxi      - база SALES: аналоги команд TAXI-db (01 ... 204)  [helper/menu.txt]
  ./help short sql       - запуск SQL-файлов, консоль psql, дерево проекта (файл.sql, psql, tree)

  пример: ./help short sales      ./help short indexes
  ./help                 - вся справка сразу (без примеров запуска)
  ./help example         - вся справка сразу с примерами запуска
'@
}

if ($A[0] -eq 'short') {
    $blk = $A[1]
    if (-not $blk) { Show-Short }
    elseif ($blk -eq 'taxi') { Show-Menu }
    elseif ($Help.Contains($blk)) { Say $Help[$blk] }
    else {
        Say "ОШИБКА: Неизвестный блок справки $blk (./help short - список блоков)"
        exit 1
    }
    exit 0
}

# ./help - вся справка без строк "пример: ...", ./help example - с примерами
if (-not $A[0] -or $A[0] -eq 'example') {
    $Ex = $A[0] -eq 'example'
    if ($Argv.Count -gt 1) {
        Say ('ОШИБКА: лишние параметры: ' + ($Argv[1..($Argv.Count - 1)] -join ' '))
        Say '  ./help  или  ./help example'
        exit 1
    }
    function Say-Help([string]$t) {
        if (-not $Ex) { $t = ($t -split "`n" | Where-Object { $_ -notmatch '^\s*пример:|^\s{40,}\./help ' }) -join "`n" }
        Say $t
    }
    Say @'
=============================================
  SALES: КОМАНДЫ БАЗЫ ДАННЫХ
=============================================
  В [] - файл, который выполняет команда; при запуске он выводится строкой ">>> Файл: ...".
  Обработчик каждой команды - helper/help.ps1 (switch, ветвь с именем команды).
  Справка по одному разделу: ./help short - список блоков, ./help short indexes - только «Индексы и замеры».
  Параметры проверяются до запуска: число, формат (даты, годы, числа, dotnet|python), значения из базы
  (категория, поставщик, коды); при ошибке команда не выполняется [helper/args.txt, helper/menu.txt].
'@
    if ($Ex) { Say '  Справка с примерами запуска; без примеров: ./help' }
    else     { Say '  Справка без примеров запуска; с примерами: ./help example, по блоку: ./help short <блок>' }
    foreach ($k in 'sales', 'indexes', 'catalog', 'backup', 'sku', 'migration', 'sql_reports', 'clients') { Say ''; Say-Help $Help[$k] }
    Show-Menu -NoExample:(-not $Ex)
    Say ''
    Say-Help $Help.sql
    if ($Ex) { exit 0 } else { exit 1 }
}

# ./help tree [all|git] [папка] - дерево файлов проекта
if ($A[0] -eq 'tree') {
    $mode = if ($A[1]) { $A[1] } else { 'all' }
    if ($Argv.Count -gt 3 -or $mode -notin 'all', 'git') {
        Say 'ОШИБКА: ./help tree [all|git] [папка]   (all - все файлы, кроме .git; git - только файлы git)'
        exit 1
    }
    $rel = ($A[2] -replace '\\', '/').Trim('/')
    if ($rel -and -not (Test-Path -LiteralPath (Join-Path $Root $rel) -PathType Container)) {
        Say "ОШИБКА: нет папки $($A[2]) в проекте"
        exit 1
    }
    $tracked = $null
    if ($mode -eq 'git') {
        $tracked = @{}
        foreach ($f in (& git -C $Root -c core.quotepath=false ls-files)) { $tracked[$f] = $true }
    }
    Say ('Дерево проекта: ' + $(if ($rel) { $rel } else { '.' }) + $(if ($mode -eq 'git') { ' (файлы git)' } else { ' (все файлы, кроме .git)' }))
    Show-Tree $rel '' $tracked
    Say ("Папок: $($TreeCount.dirs), файлов: $($TreeCount.files)")
    exit 0
}

if ($A[0] -like '*.sql') {
    Run $A[0] $A[1] $A[2] $A[3] $A[4] $A[5]
    exit 0
}

# команды-аналоги TAXI-db (./help 01 ... ./help 204): файл и параметры - из helper/menu.txt
$hit = Read-Menu | Where-Object { -not $_.StartsWith('== ') -and $_.Split('|')[0] -eq $A[0] } |
       Select-Object -First 1
if ($hit) {
    $f = $hit.Split('|') + @('', '')
    $usage = $(if ($f[2]) { "$($f[2])   " } else { '' }) + "($($f[4]))"
    Check-Params "./help $($f[0])" ([int]$f[3]) $f[6] $usage $f[5] @($Argv | Select-Object -Skip 1)
    Say ">>> ./help $($f[0]) - $($f[4])"
    Run $f[1] $A[1] $A[2] $A[3] $A[4] $A[5]
    exit 0
}

# число и формат параметров команды - по helper/args.txt
Check-Cmd './help' $Argv

switch ($A[0]) {
    # ------------------------------ SALES ------------------------------
    'db' {
        Run 'DATA/bootstrap.sql' -Stop
        exit $script:ExitCode
    }
    'counts' { Run 'helper/counts.sql' }
    { $_ -in 'goods', 'customers' } {
        Need-Task $A[1]
        Run "tasks/$($A[0])_task$($A[1]).sql" $A[2] $A[3] $A[4]
    }
    'all' {
        foreach ($t in 'goods_task1', 'goods_task2', 'customers_task1', 'customers_task2') {
            Run "tasks/$t.sql"
        }
    }

    'sales' {
        switch ($A[1]) {
            'lan'    { & powershell.exe -NoProfile -ExecutionPolicy Bypass -File lan_server/setup_lan.ps1 }
            'client' {
                # необязательный адрес сервера перед сценарием: [пользователь@]хост[:порт]
                if ($A[3] -and -not (Test-Path -LiteralPath $A[2] -PathType Leaf) -and
                    (Test-Path -LiteralPath $A[3] -PathType Leaf)) {
                    Set-Addr 'LAN_' $A[2]
                    $A = @($A[0], $A[1]) + $A[3..($A.Count - 1)]
                }
                if (-not $A[2]) { Say 'Использование: ./help sales client [пользователь@]хост[:порт] сценарий [a1 a2 a3]'; exit 1 }
                if (-not (Test-Path -LiteralPath $A[2] -PathType Leaf)) { Say "ОШИБКА: сценарий $($A[2]) не найден"; exit 1 }
                if ($A[6]) {
                    Say ('ОШИБКА: лишние параметры: ' + (($A[6..($A.Count - 1)] | Where-Object { $_ }) -join ' ') + ' (у сценария не больше трёх)')
                    exit 1
                }
                Bat 'lan_server/s_lan.bat' @(($A[2] -replace '/', '\'), $A[3], $A[4], $A[5])
            }
            default  { Say 'ОШИБКА: ./help sales lan|client'; exit 1 }
        }
    }

    # сервер преподавателя в сети PMII: те же сценарии SALES, подключение по IP
    'srv' {
        $env:PGHOST     = if ($env:SRV_HOST) { $env:SRV_HOST } else { '192.168.1.50' }
        $env:PGPORT     = if ($env:SRV_PORT) { $env:SRV_PORT } else { '5432' }
        $env:PGUSER     = if ($env:SRV_USER) { $env:SRV_USER } else { 'stud' }
        $env:PGPASSWORD = if ($env:SRV_PASS) { $env:SRV_PASS } else { '12345' }
        $env:PGDATABASE = 'sales'
        $env:PGCONNECT_TIMEOUT = '10'
        # необязательный адрес сервера: [пользователь@]хост[:порт] (содержит . @ или :)
        $sa = @($Argv | Select-Object -Skip 1)
        if ($A[1] -match '[.@:]') {
            Set-Addr 'PG' $A[1]
            $A = @($A[0]) + $A[2..($A.Count - 1)]
            $sa = @($sa | Select-Object -Skip 1)
        }
        Say "Сервер: $($env:PGHOST):$($env:PGPORT), база $($env:PGDATABASE), пользователь $($env:PGUSER)"
        Check-Cmd './help srv' $sa
        switch ($A[1]) {
            { $_ -in '', 'check' } { Run 'lan_server/check_server.sql' }
            { $_ -in 'goods', 'customers' } {
                Need-Task $A[2]
                Run "tasks/$($A[1])_task$($A[2]).sql" $A[3] $A[4] $A[5]
            }
            'all' {
                Run 'lan_server/check_server.sql'
                foreach ($t in 'goods_task1', 'goods_task2', 'customers_task1', 'customers_task2') {
                    Run "tasks/$t.sql"
                }
            }
            'psql'  { & psql.exe }
            default { Say 'ОШИБКА: ./help srv [check|all|psql|goods N|customers N [параметры]]'; exit 1 }
        }
    }

    # ------------------------------ «Индексы и замеры» ------------------------------
    'indexes' {
        $v = $A[2]
        switch ($A[1]) {
            'gen'     { Run 'big_db_indexes/add_data.sql' $A[2] }
            'restore' { Run 'big_db_indexes/restore_sales.sql' }
            'tbs'     { Run 'big_db_indexes/tablespace.sql' $A[2] }
            'time'    { Need-Profile $v @('products', 'stores'); Run 'big_db_indexes/time_current.sql' $v $A[3] }
            'timing'  { Need-Profile $v @('products', 'stores'); Run 'big_db_indexes/time_timing.sql' $v $A[3] }
            'idx'     { Need-Profile $v @('products', 'stores'); Run 'big_db_indexes/idx_names.sql' $v }
            'idx1'    { Need-Profile $v @('products', 'stores'); Run 'big_db_indexes/idx_1.sql' $v $A[3] }
            'idx0'    { Need-Profile $v @('products', 'stores'); Run 'big_db_indexes/idx_0.sql' $v }
            'pk1'     { Need-Profile $v @('products', 'stores'); Run 'big_db_indexes/create_ref0.sql' $v }
            'pk0'     { Need-Profile $v @('products', 'stores'); Run 'big_db_indexes/create_ref1.sql' $v }
            'copy'    { Need-Profile $v @('products', 'stores'); Run 'big_db_indexes/copy_ref.sql' $v }
            'explain' { Need-Profile $v @('products', 'stores'); Run 'big_db_indexes/explain.sql' $v $A[3] }
            'measure' { Need-Profile $v @('products', 'stores'); Run 'big_db_indexes/measure.sql' $v $A[3]
                        Show-Text "results/indexes_$($v)_results.txt" }
            'results' { Need-Profile $v @('products', 'stores'); Show-Text "results/indexes_$($v)_results.txt" }
            # сравнение планов запросов: ./help indexes def suppliers|category [шаг] [параметры] (big_db_indexes/def_*.sql)
            'def'     {
                if ($A[2] -eq 'restore') {
                    if ($Argv.Count -gt 3) { Say 'ОШИБКА: у ./help indexes def restore нет параметров'; exit 1 }
                    Run 'big_db_indexes/def_restore.sql'
                }
                else {
                    Need-Profile $v @('suppliers', 'category')
                    $step = if ($A[3]) { $A[3] } else { 'all' }
                    # индексы сценария (без параметров запроса)
                    $idxFile = @{ 'idx' = 'big_db_indexes/def_show_idx.sql'; 'idx_drop' = 'big_db_indexes/def_idx_drop.sql'
                                  'idx_add' = 'big_db_indexes/def_idx_add.sql' }[$step]
                    # параметров запроса: products - не больше двух поставщиков, stores - одна категория
                    $max = if ($idxFile) { 4 } elseif ($v -eq 'suppliers') { 6 } else { 5 }
                    if ($Argv.Count -gt $max) {
                        Say ('ОШИБКА: лишние параметры: ' + ($Argv[$max..($Argv.Count - 1)] -join ' '))
                        Say '  ./help indexes def suppliers [all|1|2|3] ["поставщик1" "поставщик2"]   ./help indexes def category [all|1|2|3] [категория]'
                        Say '  ./help indexes def suppliers|category idx|idx_drop|idx_add   ./help indexes def restore'
                        exit 1
                    }
                    $file = @{ 'all' = 'big_db_indexes/def_z_all.sql'; '1' = 'big_db_indexes/def_z1_query.sql'
                               '2' = 'big_db_indexes/def_z2_noidx.sql'; '3' = 'big_db_indexes/def_z3_idx.sql' }[$step]
                    if ($idxFile) { Run $idxFile $v }
                    elseif (-not $file) {
                        Say 'ОШИБКА: ./help indexes def suppliers|category [all|1|2|3|idx|idx_drop|idx_add] [параметры]  или  ./help indexes def restore'
                        exit 1
                    }
                    else {
                        # поставщики (products) или категория (stores) должны быть в базе - иначе задание не запускается
                        Run 'big_db_indexes/def_check_args.sql' $v $A[4] $A[5] -Stop
                        if ($script:ExitCode -ne 0) { exit 1 }
                        Run $file $v $A[4] $A[5]
                    }
                }
            }
            default   { Say 'ОШИБКА: ./help indexes gen|restore|tbs|time|timing|idx|idx1|idx0|pk1|pk0|copy|explain|measure|results|def'; exit 1 }
        }
    }

    'catalog' {
        switch ($A[1]) {
            'install' { Run 'catalog/install.sql' -Stop }
            'check'   { Run 'catalog/check.sql' -Stop }
            default   { Say 'ОШИБКА: ./help catalog install|check'; exit 1 }
        }
        exit $script:ExitCode
    }
    # ------------------------------ Резервное копирование ------------------------------
    'backup' {
        switch ($A[1]) {
            'all' {
                $v = if ($A[2]) { $A[2] } else { 'single' }
                Need-Profile $v @('single', 'multipart')
                if ($A[3]) { $env:BACKUP_WORK = $A[3] -replace '/', '\' }
                Bat 'backup/run_all.bat' @($v) 'cp1251' "results/backup_$($v)_protocol.txt"
            }
            'base'  {
                if ($A[2]) { $env:BACKUP_BASE = $A[2] }
                Bat 'backup/create_base.bat' @() 'cp1251'
            }
            'tasks' {
                if (-not $A[2]) { Say 'Использование: ./help backup tasks N [база] [single|multipart]'; exit 1 }
                # необязательные параметры в любом порядке: single|multipart - сценарий, иначе - база
                $db = ''
                foreach ($p in $A[3], $A[4]) {
                    if ($p -in 'single', 'multipart') { $env:BACKUP_VARIANT = $p }
                    elseif ($p -and $db) { Say "ОШИБКА: две базы ($db, $p) - укажите базу и сценарий single|multipart"; exit 1 }
                    elseif ($p) { $db = $p }
                }
                Bat 'backup/tasks.bat' @($A[2], $db)
            }
            { $_ -in 'dump1', 'dump2' } {
                if ($A[2]) { $env:BACKUP_BASE = $A[2] }
                Bat "backup/dump-$($A[1].Substring(4)).bat"
            }
            'dump3' {
                if ($A[3]) { $env:BACKUP_BASE = $A[3] }
                Bat 'backup/dump-3.bat' @($A[2])
            }
            'dumpn' {
                if ($A[3]) { $env:BACKUP_BASE = $A[3] }
                Bat 'backup/dump-n.bat' @($A[2])
                if ($script:ExitCode -ne 0) { exit 1 }
            }
            'drop' {
                if ($A[2]) { $env:BACKUP_BASE = $A[2] }
                Bat 'backup/drop.bat' @() 'cp1251'
                if ($script:ExitCode -ne 0) { exit 1 }
            }
            'restore' {
                if ($A[3]) { $env:BACKUP_BASE = $A[3] }
                Bat 'backup/restore.bat' @($A[2]) 'cp1251'
                if ($script:ExitCode -ne 0) { exit 1 }
            }
            # проверка восстановления: восстановление базы из архива сценария, затем задача с параметрами
            'def' {
                $v = $A[2]
                Need-Profile $v @('single', 'multipart')
                $env:BACKUP_DEF_NOTASK = '1'
                Bat 'backup/def_restore.bat' @($v) 'cp1251'
                $env:BACKUP_DEF_NOTASK = $null
                if ($script:ExitCode -ne 0) { exit 1 }
                $task = @{ 'single' = 'goods_task1'; 'multipart' = 'customers_task2' }[$v]
                $db = $env:PGDATABASE
                $env:PGDATABASE = if ($env:BACKUP_BASE) { $env:BACKUP_BASE } else { 'base' }
                Run "tasks/$task.sql" $A[3] $A[4] $A[5]
                $env:PGDATABASE = $db
            }
            default { Say 'ОШИБКА: ./help backup all|base|tasks|dump1|dump2|dump3|dumpn|drop|restore|def'; exit 1 }
        }
    }

    'sku' {
        if ($A[1] -ne 'install' -or -not $A[2] -or $A[3]) {
            Say 'ОШИБКА: ./help sku install путь_к_DLL'
            exit 1
        }
        Run 'sku_extension/install.sql' $A[2] -Stop
        exit $script:ExitCode
    }
    # ------------------------------ Миграция ------------------------------
    'migration' {
        switch ($A[1]) {
            'setup' {
                foreach ($f in 'create_DB', 'create_temp1', 'insert_temp1', 'select_from_temp1') {
                    Bat 'migration/s_TCP.bat' @("migration\SETUP\$f")
                }
            }
            'sel2'     { Bat 'migration/COPY/make_sel2.bat' }
            'createdb' { Bat 'migration/s_TCP.bat' @('migration\COPY\create_DB') }
            'copy'     { Bat 'migration/COPY/copy_to_MS_SQL.bat' @() 'cp1251' }
            'disp'     { Bat 'migration/COPY/disp.bat' }
            { $_ -in 'goods', 'customers' } {
                Need-Task $A[2]
                Bat 'migration/s.bat' @("migration\tasks\$($A[1])_task$($A[2]).sql", $A[3], $A[4], $A[5])
            }
            'console'  { & .\migration\s0.bat }
            'def' {
                if ($A[2] -eq 'rollback') {
                    Need-Profile $A[3] @('categories', 'customers')
                    Bat 'migration/def/def_snapshot.bat' @('rollback', $A[3]) 'cp1251'
                    exit $script:ExitCode
                }
                $files = @{
                    'categories' = 'def_z_all'
                    'customers' = 'def_z_all'
                    'drop' = 'def_z1_drop'
                    'dump' = 'def_z2_dump'
                    'create' = 'def_z3_create'
                    'count' = 'def_z3_count'
                    'restore' = 'def_restore'
                }
                $file = $files[[string]$A[2]]
                if (!$file) { Say 'ОШИБКА: ./help migration def categories|customers|drop|dump|create|count|restore|rollback'; exit 1 }
                $variant = if ($A[2] -in 'categories', 'customers') { $A[2] } elseif ($A[3]) { $A[3] } else { 'categories' }
                Bat "migration/def/$file.bat" @($variant) 'cp1251'
                exit $script:ExitCode
            }
            default    { Say 'ОШИБКА: ./help migration setup|sel2|createdb|copy|disp|goods|customers|console|def'; exit 1 }
        }
    }

    # ------------------------------ Отчёты SQL Server ------------------------------
    'sql_reports' {
        switch ($A[1]) {
            'create' {
                Bat 'sql_server_reports/s.bat' @('sql_server_reports\create_objects.sql') 'cp1251'
                exit $script:ExitCode
            }
            'rollback' {
                Bat 'migration/def/def_snapshot.bat' @('rollback', 'sql_reports') 'cp1251'
                exit $script:ExitCode
            }
            '1' {
                Bat 'sql_server_reports/s.bat' @('sql_server_reports\calculate1.sql', $A[2], $A[3], $A[4], $A[5], $A[6])
                exit $script:ExitCode
            }
            '2'      { Bat 'sql_server_reports/s.bat' @('sql_server_reports\calculate2.sql', $A[2], $A[3], $A[4], $A[5]) }
            'def' {
                Need-Profile $A[2] @('boundary', 'invalid')
                Bat 'sql_server_reports/def_bonus.bat' @($A[2]) 'cp1251'
                exit $script:ExitCode
            }
            default  { Say 'ОШИБКА: ./help sql_reports create|1|2|def|rollback'; exit 1 }
        }
    }

    # ------------------------------ Приложения ------------------------------
    'clients' {
        try {
            switch ($A[1]) {
                'build' { Bat 'clients/dotnet/cs.bat' @($A[2]) 'cp866' }
                { $_ -in 'dotnet', 'python' } {
                    Bat "clients/$($A[1])/run.bat" @($Argv | Select-Object -Skip 2)
                    exit $script:ExitCode
                }
                default { Say 'ОШИБКА: ./help clients build|dotnet|python'; exit 1 }
            }
        }
        finally {
            # В классической консоли Windows оставляем однобайтовый ввод.
            # Программы и перенаправленный вывод по-прежнему используют UTF-8.
            if (-not [Console]::IsInputRedirected) {
                [Console]::InputEncoding = [Text.Encoding]::GetEncoding(1251)
            }
        }
    }

    'psql'  { & psql.exe -X }

    default { Say "ОШИБКА: Неизвестная команда $($A[0]) (./help - список команд)"; exit 1 }
}
exit 0
