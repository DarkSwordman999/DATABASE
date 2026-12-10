"""Руководство по сценарию запуска ./help (./h): reports/docx/Руководство_по_сценарию_help.docx
Запуск из корня проекта: python reports/make_help_doc.py
Таблицы команд строятся из справки helper/help.ps1 (блоки $Help.<блок>) и helper/menu.txt,
примеры вывода - из reports/out/help_*.txt (bash reports/capture.sh help).
"""
import re

from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_BREAK

from docgen import CITY_YEAR, DISCIPLINE, OS, PG, PSQL, Report, read

NAME = "Руководство_по_сценарию_help.docx"

# блоки справки: ключ $Help.<блок> и заголовок раздела руководства
BLOCKS = [
    ("sales", "SALES: база SALES, задания вариантов, сервер в сети"),
    ("indexes", "Индексы и замеры: объёмная БД, индексы, EXPLAIN и сравнение планов запросов"),
    ("lr3", "ЛР3: пользовательские типы"),
    ("lr4", "ЛР4: резервное копирование и восстановление"),
    ("lr5", "ЛР5: функции пользователя на C"),
    ("lr6", "ЛР6: копирование базы в MS SQL Server"),
    ("lr7", "ЛР7: представления и функции MS SQL Server"),
    ("lr8", "ЛР8: программы с данными MS SQL Server"),
    ("sql", "Запуск SQL-файлов, консоль psql, отчёты"),
]


class Manual(Report):
    """Документ с оформлением отчётов (docgen.Report), но своим титульным листом."""

    def __init__(self):
        super().__init__(0, "Сценарий запуска лабораторных работ ./help (./h)", "20 и 22")

    def _title_page(self):
        c = self._center
        c("МИНОБРНАУКИ РОССИИ")
        c()
        c("Федеральное государственное бюджетное образовательное учреждение")
        c("высшего образования")
        c("«Тульский государственный университет»")
        c()
        c("Институт прикладной математики и компьютерных наук")
        for _ in range(5):
            c()
        c("РУКОВОДСТВО ПОЛЬЗОВАТЕЛЯ", size=17, bold=True)
        c(f"по дисциплине «{DISCIPLINE}»")
        c()
        c(f"«{self.topic}»", bold=True)
        c()
        c(f"Варианты {self.variant}")
        for _ in range(15):
            c()
        c(CITY_YEAR)
        self.doc.add_paragraph().add_run().add_break(WD_BREAK.PAGE)


def help_blocks():
    """Тексты блоков справки $Help.<блок> = @' ... '@ из helper/help.ps1."""
    src = read("helper/help.ps1")
    return {m.group(1): m.group(2)
            for m in re.finditer(r"^\$Help\.(\w+) = @'\n(.*?)\n'@", src, re.S | re.M)}


def parse_block(text):
    """Строки блока справки -> части [(подзаголовок, [(команда, назначение, файлы, пример)], [примечания])]."""
    parts = [["", [], []]]
    for line in text.splitlines():
        s = line.strip()
        if not s or s.startswith("=========="):
            continue
        m = re.match(r"^--- (.*) ---$", s)
        if m:
            parts.append([m.group(1), [], []])
            continue
        rows, notes = parts[-1][1], parts[-1][2]
        # пример (несколько - через 3 и более пробела) и его строки-продолжения
        if rows and (s.startswith("пример:") or re.match(r"^\s{40,}\./help ", line)):
            ex = re.sub(r"\s{3,}", "\n", s.removeprefix("пример:").strip())
            rows[-1][3] = (rows[-1][3] + "\n" + ex).strip()
            continue
        m = re.match(r"^(\./help .+?)\s+- (.*)$", s)
        if m:
            desc, files = m.group(2), ""
            f = re.search(r"\s+\[([^\]]+)\]$", desc)
            if f:
                desc, files = desc[:f.start()], f.group(1)
            rows.append([m.group(1), desc, files, ""])
        else:
            notes.append(s.strip("()"))
    return [p for p in parts if p[1] or p[2]]


def menu_sections():
    """helper/menu.txt -> [(раздел, [(команда, описание, файл, пример)])]."""
    sections = []
    for line in read("helper/menu.txt").splitlines():
        if not line or line.startswith("#"):
            continue
        if line.startswith("== "):
            sections.append((line[3:].capitalize(), []))
            continue
        f = line.split("|") + [""] * 7
        cmd = f"./help {f[0]}" + (f" {f[2]}" if f[2] else "")
        sections[-1][1].append((cmd, f[4], f[1], f"./help {f[0]} {f[5]}" if f[5] else ""))
    return sections


def build():
    r = Manual()

    r.h1("1. Назначение")
    r.p("Сценарий **help** (в Git Bash - **h**) - единая точка запуска всех лабораторных работ "
        "по дисциплине на учебной базе торговой организации SALES для вариантов 20 и 22: "
        "создание базы, задания вариантов, замеры времени запросов и индексы, пользовательские "
        "типы, резервное копирование, функции на C, перенос в MS SQL Server, программы на C# и "
        "Python, а также аналоги команд проекта TAXI-db. Пользователь вводит короткую команду "
        "вида **./help <команда> [параметры]**, сценарий проверяет параметры, выводит имя "
        "выполняемого файла и запускает нужный сценарий psql, командный файл .bat или программу.")
    r.p("Сценарии ./help и ./h содержат одинаковый набор команд и одинаковую справку; ./help "
        "работает в PowerShell или cmd без Git Bash, ./h - в Git Bash. Ниже команды приведены "
        "для ./help; для Git Bash в них нужно заменить ./help на ./h.")

    r.h1("2. Состав сценария")
    r.table(["Файл", "Назначение"], [
        ("help.cmd", "командный файл: запускает helper/help.ps1 в PowerShell с ключом "
                     "-ExecutionPolicy Bypass, поэтому политику выполнения менять не нужно"),
        ("helper/help.ps1", "сценарий PowerShell: справка, проверка параметров, обработка команд "
                            "(switch, ветвь с именем команды)"),
        ("h", "сценарий Git Bash с той же логикой (case, ветвь с именем команды)"),
        ("helper/args.txt", "число и типы параметров команд лабораторных работ"),
        ("helper/menu.txt", "аналоги команд TAXI-db: код, файл, параметры, описание, пример, типы"),
        ("helper/check_db.sql, helper/check_db_one.sql",
         "проверка значений параметров по базе sales (категория, поставщик, товар, коды)"),
        ("lab6/check_db.sql", "та же проверка по базе SALES в MS SQL Server (команды lr6-lr8)"),
        ("big_db_indexes/def_check_args.sql", "проверка параметров команд сравнения планов запросов (indexes def)"),
        ("helper/abort.sql", "прерывание сценария psql при неверных параметрах (код выхода 3)"),
        ("helper/fixenc.pl", "фильтр ./h: служебные сообщения psql из CP1251 в UTF-8 "
                             "(в ./help - функция Fix-Line)"),
        ("s.bat, s0.bat, s1.bat", "запуск сценария в базе sales / консоль psql / сценарий в базе "
                                  "postgres из cmd без сценария help"),
    ], "Файлы сценария запуска", widths=[5.5, 11], size=11)

    r.h1("3. Запуск и окружение")
    r.p("Команды выполняются из корня проекта. Нужны PostgreSQL 18 (psql в PATH); для ЛР4 - "
        "WinRAR, для ЛР5 - Visual Studio 2022, для ЛР6-ЛР8 - SQL Server (LocalDB или Express), "
        "для ЛР8 (в.22) - Python с pyodbc. Для ./h дополнительно нужен Git Bash.")
    r.bullets([
        "**Подключение к PostgreSQL** - переменные окружения PGHOST (localhost), PGPORT (5432), "
        "PGUSER (postgres), PGDATABASE (sales); заданные заранее значения не перезаписываются, "
        "клиентская кодировка - UTF8.",
        "**Параметры сценариев psql** передаются через стандартный ввод командами "
        "\\set arg1 ... arg5, затем \\i <файл>: psql под Windows получает аргументы командной "
        "строки в CP1251, и кириллица в ключе -v искажается.",
        "**Вывод** - в UTF-8; служебные сообщения psql, приходящие в CP1251, перекодируются.",
        "**Перед выполнением** выводится строка «>>> Файл: <путь>» - какой файл запускается; "
        "этот же файл указан в справке в квадратных скобках.",
    ])

    r.h1("4. Справка")
    r.table(["Команда", "Что выводит"], [
        ("./help", "вся справка: все блоки и команды без строк «пример: ...»"),
        ("./help example", "вся справка с примерами запуска под каждой командой"),
        ("./help short", "список блоков справки и команды для вывода каждого"),
        ("./help short <блок>", "один блок с примерами: sales, indexes, lr3 … lr8, taxi, sql; вместо lrN можно "
                                "указать имя блока, например sales или indexes"),
    ], "Команды справки", widths=[5, 11.5], size=11)
    r.output("help_short", "список блоков справки")
    r.output("help_short3", "один блок справки (ЛР3)")

    r.h1("5. Команды")
    r.p("Таблицы построены по справке сценария helper/help.ps1. В столбце «Файл» - сценарий, "
        "который выполняет команда; параметры в квадратных скобках необязательны, при пропуске "
        "берётся значение по умолчанию; 20|22 - номер варианта.")
    blocks = help_blocks()
    for n, (key, title) in enumerate(BLOCKS, 1):
        r.h2(f"5.{n}. {title}")
        for sub, rows, notes in parse_block(blocks[key]):
            if sub:
                r.p(f"**{sub[0].upper() + sub[1:]}**")
            if rows:
                r.table(["Команда", "Назначение", "Файл", "Пример"], rows,
                        f"Команды: {sub or title}", widths=[4.2, 5.3, 3.8, 3.2], size=9)
            for note in notes:          # примечание справки - без выравнивания по ширине
                r.p(note[0].upper() + note[1:] + ".").alignment = WD_ALIGN_PARAGRAPH.LEFT
    n = len(BLOCKS) + 1
    r.h2(f"5.{n}. Аналоги команд TAXI-db")
    r.p("Команды с числовым кодом повторяют команды проекта TAXI-db для базы SALES; код, файл, "
        "параметры и описание берутся из таблицы helper/menu.txt.")
    for sec, rows in menu_sections():
        r.table(["Команда", "Описание", "Файл", "Пример"], rows, f"Аналоги TAXI-db: {sec.lower()}",
                widths=[4.2, 5.3, 3.8, 3.2], size=9)
    r.output("help_menu17", "аналог команды TAXI-db с выводом выполняемого файла")

    r.h1("6. Проверка параметров")
    r.p("Параметры любой команды проверяются **до запуска**; при ошибке команда не выполняется, "
        "выводятся причина, строка использования и (для значений из базы) список допустимых "
        "значений. Проверяются:")
    r.bullets([
        "**число параметров** - лишние параметры и недостающие обязательные;",
        "**формат** - вариант 20|22, дата ДД.ММ.ГГГГ (реальная), год, целое и дробное число "
        "(дробная часть через точку), день недели пн … вс, время года, btree|hash, размер тома rar;",
        "**период** - начальная дата (год) не позже конечной;",
        "**значения из базы** - категория, поставщик, товар, клиент, сотрудник, район и коды: "
        "в PostgreSQL (helper/check_db.sql), для lr6-lr8 - в MS SQL Server (lab6/check_db.sql).",
    ])
    r.table(["Тип", "Допустимое значение"], [
        ("variant", "20 или 22"), ("int / n", "целое > 0 / целое ≥ 0"), ("num", "число, 8.5"),
        ("year / date", "год ГГГГ / дата ДД.ММ.ГГГГ"), ("dow / season", "пн … вс / зима … осень"),
        ("idx", "btree или hash"), ("size", "размер тома rar: 8k, 10k, 1m"),
        ("cat, cat~, prov, goods", "категория, часть наименования категории, поставщик, товар - "
                                   "из базы"),
        ("surname, emp", "фамилия клиента, имя сотрудника - из базы"),
        ("prov#, goods#, client#, emp#, district#", "код - целое число, существующее в базе"),
        ("text", "любое значение"),
    ], "Типы параметров (helper/args.txt, helper/menu.txt)", widths=[5.5, 11], size=11)
    for name, cap in (("help_err_period", "ошибка: начало периода позже конца"),
                      ("help_err_date", "ошибка: несуществующая дата"),
                      ("help_err_variant", "ошибка: неверный номер варианта"),
                      ("help_err_prov", "ошибка: значения нет в базе, список допустимых"),
                      ("help_err_extra", "ошибка: лишний параметр"),
                      ("help_err_cmd", "ошибка: неизвестная команда")):
        r.output(name, cap)

    r.h1("7. Коды завершения")
    r.table(["Код", "Когда"], [
        ("0", "команда выполнена; ./help example, ./help short [блок]"),
        ("1", "неверные параметры, неизвестная команда или блок справки, файл не найден; "
              "./help без параметров (выводит справку)"),
    ], "Коды завершения ./help и ./h", widths=[2, 14.5], size=11)

    r.h1("8. Добавление команды")
    r.p("Чтобы добавить команду лабораторной работы, нужно согласованно изменить оба сценария:")
    r.bullets([
        "строку справки (и строку «пример:» для вариантов 20 и 22) - в блок $Help.<блок> "
        "сценария helper/help.ps1 и в функцию help_<блок> сценария h, с файлом в [];",
        "ветвь обработки - в switch сценария helper/help.ps1 и в case сценария h;",
        "строку проверки параметров - в helper/args.txt: команда|обязательных|типы|использование;",
        "для аналога TAXI-db достаточно строки в helper/menu.txt: "
        "код|файл|параметры|обязательных|описание|пример|типы;",
        "проверить обе обёртки запуском на правильных и ошибочных параметрах, а также "
        "bash -n h и разбор helper/help.ps1.",
    ])
    r.code(read("helper/args.txt"), "файл helper/args.txt (типы параметров команд)", size=7.5)

    r.software([OS, PG, PSQL, ("PowerShell", "Windows PowerShell 5.1"),
                ("Git Bash (для ./h)", "Git for Windows")])
    return r


if __name__ == "__main__":
    print(build().save(NAME))
