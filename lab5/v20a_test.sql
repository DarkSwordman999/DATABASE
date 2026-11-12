-- ЛР5, вариант 20, АНАЛОГИ функций:
--   f2a(varchar) -> varchar  - ALLTRIM + ФИГУРНЫЕ скобки { }, на C (v20a.dll!f2a_brackets)
--   v20_alltrim   - исходная функция из v20.dll, используется как есть (не переписывается)
-- Сборка:  lab5\build_a.bat 20   (-> D:\PG_DLL\v20a.dll)
-- Запуск:  ./help lr5a 20 [каталог_dll]   s.bat lab5\v20a_test.sql [каталог_dll]
\set ON_ERROR_STOP on
\if :{?arg1} \else \set arg1 '' \endif
SELECT CASE WHEN :'arg1' > '' THEN :'arg1' ELSE 'D:/PG_DLL' END AS dll_dir \gset
\set dll :dll_dir/v20a.dll
\echo 'Библиотека: ' :dll

DROP FUNCTION IF EXISTS f2a(varchar);
CREATE FUNCTION f2a(varchar) RETURNS varchar
  AS :'dll', 'f2a_brackets'
  LANGUAGE C IMMUTABLE STRICT;

\df f2a

DROP TABLE IF EXISTS t_lr5_v20a;
CREATE TABLE t_lr5_v20a (
  n  int PRIMARY KEY,
  x  float8,
  s  varchar(40)
);
INSERT INTO t_lr5_v20a VALUES
  (1,  3.7,    '   Иванов Иван   '),
  (2, -3.2,    E'\t Товар\t 5 \t'),
  (3,  5.0,    'без пробелов'),
  (4, -0.5,    E' \t \t '),
  (5,  NULL,   NULL);

\echo '--- Аналог f2a на таблице T (скобки { } ставит C) ---'
SELECT n,
       '[' || s || ']'                          AS "исходная s",
       v20_alltrim(s)                           AS "v20_alltrim",
       f2a(s)                                   AS "f2a(s)",
       f2a(s) = '{' || v20_alltrim(s) || '}'    AS "f2a = {v20_alltrim}",
       f2a(s) = '{' || btrim(s, E' \t') || '}'  AS "f2a = {btrim}"
  FROM t_lr5_v20a
 ORDER BY n;

\echo '--- f2a с константами и STRICT ---'
SELECT f2a('   a b   ') AS "f2a('   a b   ')",
       f2a(NULL) IS NULL AS "f2a(NULL)=NULL";

\echo '--- Сравнение с исходной v20_alltrim (v20.dll не менялась) ---'
SELECT v20_alltrim('   a b   ') AS "v20_alltrim",
       f2a('   a b   ')         AS "f2a";