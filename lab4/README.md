# 💾 lab4 — ЛР4: резервное копирование и восстановление

ЛР4 «Резервное копирование и восстановление баз данных в PostgreSQL»: база BASE создаётся из данных [ЛР1](../DATA), копируется утилитой `pg_dump` в текстовый файл, в архив rar и в многотомный архив rar, затем восстанавливается из каждой копии. Правильность проверяется контрольными задачами варианта и сравнением результатов командой `fc`.

[← к общему описанию проекта](../README.md)

## Файлы

| Файл | Назначение |
|---|---|
| [`run_all.bat`](run_all.bat) | пп. 1–10 задания целиком для варианта 20 или 22 (протокол — [`../results/lr4_vNN_protocol.txt`](../results)) |
| [`create_base.bat`](create_base.bat) | создать базу (по умолчанию `base`) из данных ЛР1 |
| [`tasks.bat`](tasks.bat) | контрольные задачи → файлы `taskN-01` (задание 1 ЛР1 варианта), `taskN-02` (задание 2), `taskN-03` (число строк в таблицах) |
| [`dump-1.bat`](dump-1.bat), [`dump-2.bat`](dump-2.bat), [`dump-3.bat`](dump-3.bat) | `pg_dump` в текстовый файл / в rar / в многотомный rar (размер тома, по умолчанию 8k) |
| [`dump-n.bat`](dump-n.bat) | `pg_dump` в rar-архив ровно из N томов (N=1 — однотомный `base_rar.rar`); размер тома подбирается по размеру сжатой копии |
| [`drop.bat`](drop.bat) | удалить базу BASE (`DROP DATABASE ... WITH (FORCE)`); системные базы удалить нельзя |
| [`restore.bat`](restore.bat) | восстановить базу BASE из N-томного архива: N=1 — `base_rar.rar`, N≥2 — `base_rarM.part1..N.rar`; число томов в каталоге должно совпасть с N |
| [`def_restore.bat`](def_restore.bat) | защита ЛР4: `drop.bat` + `restore.bat N` — в.20 из однотомного `base_rar.rar`, в.22 из многотомного `base_rarM.part*.rar`; архив проверяется до удаления базы; затем прикладная задача варианта (в.20 — задача 1, в.22 — задача 2) |
| [`config.bat`](config.bat) | настройки: каталог копий (по умолчанию `lab4/work`), база, путь к `Rar.exe` |

Каталог `lab4/work` создаётся при запуске и в git не хранится. При нехватке места на диске C: его можно переопределить: `$env:LR4_WORK='D:/LR4_WORK'; ./help lr4 all 20`.

## Запуск

```powershell
./help lr4 all 20              # пп. 1-10 для варианта 20;   ./help lr4 all 22 D:/LR4_WORK
./help lr4 base                # создать базу base
./help lr4 tasks 0 base 22     # контрольные задачи варианта 22 -> task0-01..03
./help lr4 dump1               # копия в текстовый файл;  ./help lr4 dump2 - в rar
./help lr4 dump3 8k            # многотомный rar с томами по 8 КБ
./help lr4 dumpn 3             # rar ровно из 3 томов (dumpn 1 - однотомный base_rar.rar)
./help lr4 drop                # удалить базу base
./help lr4 restore 3           # восстановить base из 3-томного архива (restore 1 - из base_rar.rar)
./help lr4 def 20              # защита: DROP base, восстановление из base_rar.rar, задача 1 в.20
./help lr4 def 22 2018 2022 зима   # защита: восстановление из base_rarM.part*.rar, задача 2 в.22
```

## Результаты

| Копия | Размер |
|---|---|
| `base_save` (текст) | 48 741 байт |
| `base_rar.rar` | 14 674 байт |
| `base_rarM.part1.rar` + `part2.rar` | 8 192 + 6 647 байт |

Результаты контрольных задач после восстановления из текстового дампа и из rar-архива совпадают с исходными (`fc: no differences encountered`) — [`../results/lr4_v20_protocol.txt`](../results/lr4_v20_protocol.txt), [`../results/lr4_v22_protocol.txt`](../results/lr4_v22_protocol.txt); эталонные результаты задач — [`../results/lr4`](../results/lr4).
