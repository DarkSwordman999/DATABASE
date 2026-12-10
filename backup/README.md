# Резервное копирование и восстановление

Для проверки восстановления в PostgreSQL база BASE создаётся из данных [SALES](../DATA), копируется утилитой `pg_dump` в текстовый файл, в архив rar и в многотомный архив rar, затем восстанавливается из каждой копии. Правильность проверяется контрольными задачами сценария и сравнением результатов командой `fc`.

[← к общему описанию проекта](../README.md)

## Файлы

| Файл | Назначение |
|---|---|
| [`run_all.bat`](run_all.bat) | пп. 1–10 задания целиком для сценария single или multipart (протокол — [`../results/backup_<профиль>_protocol.txt`](../results)) |
| [`create_base.bat`](create_base.bat) | создать базу (по умолчанию `base`) из данных SALES |
| [`tasks.bat`](tasks.bat) | контрольные задачи → файлы `taskN-01` (задание 1 SALES сценария), `taskN-02` (задание 2), `taskN-03` (число строк в таблицах) |
| [`dump-1.bat`](dump-1.bat), [`dump-2.bat`](dump-2.bat), [`dump-3.bat`](dump-3.bat) | `pg_dump` в текстовый файл / в rar / в многотомный rar (размер тома, по умолчанию 8k) |
| [`dump-n.bat`](dump-n.bat) | `pg_dump` в rar-архив ровно из N томов (N=1 — однотомный `base_rar.rar`); размер тома подбирает `split-n.bat` |
| [`drop.bat`](drop.bat) | удалить базу BASE (`DROP DATABASE ... WITH (FORCE)`); системные базы удалить нельзя |
| [`restore.bat`](restore.bat) | восстановить базу BASE из N-томного архива (N — любое): N=1 — `base_rar.rar`, N≥2 — `base_rarM.part1..N.rar`; если архива из N томов нет, имеющийся перепаковывается в N томов (`arc-n.bat`) |
| [`arc-n.bat`](arc-n.bat) | подготовить архив ровно из N томов: извлечь копию из имеющегося `base_rarM.part*.rar` или `base_rar.rar` и перепаковать (база не нужна) |
| [`split-n.bat`](split-n.bat) | упаковать файл копии в архив ровно из N томов; размер тома — двоичным поиском. rar не делает тома меньше 1000 байт: если сжатая копия не делится на N томов, она хранится без сжатия (`-m0`); для базы SALES (48 741 байт) — до 59 томов |
| [`def_restore.bat`](def_restore.bat) | проверка восстановления: `drop.bat` + `restore.bat N` — single из однотомного `base_rar.rar`, multipart из многотомного `base_rarM.part*.rar`; архив проверяется до удаления базы; затем прикладная задача сценария (single — задача 1, multipart — задача 2) |
| [`config.bat`](config.bat) | настройки: каталог копий (по умолчанию `backup/work`), база, путь к `Rar.exe` |

Каталог `backup/work` создаётся при запуске и в git не хранится. При нехватке места на диске C: его можно переопределить: `$env:BACKUP_WORK='D:/BACKUP_WORK'; ./help backup all single`.

## Запуск

```powershell
./help backup all single              # пп. 1-10 для сценария single;   ./help backup all multipart D:/BACKUP_WORK
./help backup base                # создать базу base
./help backup tasks 0 base multipart     # контрольные задачи сценария multipart -> task0-01..03
./help backup dump1               # копия в текстовый файл;  ./help backup dump2 - в rar
./help backup dump3 8k            # многотомный rar с томами по 8 КБ
./help backup dumpn 3             # rar ровно из 3 томов (dumpn 1 - однотомный base_rar.rar)
./help backup drop                # удалить базу base
./help backup restore 7           # восстановить base из 7-томного архива (нет такого - перепаковать имеющийся)
./help backup def single              # проверка восстановления: DROP base, восстановление из base_rar.rar, задача 1 single
./help backup def multipart 2018 2022 зима   # проверка восстановления: восстановление из base_rarM.part*.rar, задача 2 multipart
```

## Результаты

| Копия | Размер |
|---|---|
| `base_save` (текст) | 48 741 байт |
| `base_rar.rar` | 14 674 байт |
| `base_rarM.part1.rar` + `part2.rar` | 8 192 + 6 647 байт |

Результаты контрольных задач после восстановления из текстового дампа и из rar-архива совпадают с исходными (`fc: no differences encountered`) — [`../results/backup_single_protocol.txt`](../results/backup_single_protocol.txt), [`../results/backup_multipart_protocol.txt`](../results/backup_multipart_protocol.txt); эталонные результаты задач — [`../results/backup`](../results/backup).
