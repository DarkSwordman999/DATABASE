-- ЛР5, вариант 22, АНАЛОГИ функций:
--   f1a(float8) -> float8 - 2 + cosd(x), на C (v22a.dll!f1a_plus2_cosd)
--   v22_cosd   - исходная функция из v22.dll, используется как есть (не переписывается)
--   cosd(x)    - встроенная функция PostgreSQL, для сверки
-- Сборка:  lab5\build_a.bat 22   (-> D:\PG_DLL\v22a.dll)
-- Запуск:  ./help lr5a 22 [каталог_dll]   s.bat lab5\v22a_test.sql [каталог_dll]
\set ON_ERROR_STOP on
\if :{?arg1} \else \set arg1 '' \endif
SELECT CASE WHEN :'arg1' > '' THEN :'arg1' ELSE 'D:/PG_DLL' END AS dll_dir \gset
\set dll :dll_dir/v22a.dll
\echo 'Библиотека: ' :dll

DROP FUNCTION IF EXISTS f1a(float8);
CREATE FUNCTION f1a(float8) RETURNS float8
  AS :'dll', 'f1a_plus2_cosd'
  LANGUAGE C IMMUTABLE STRICT;

\df f1a

DROP TABLE IF EXISTS t_lr5_v22a;
CREATE TABLE t_lr5_v22a (
  n  int PRIMARY KEY,
  x  float8
);
INSERT INTO t_lr5_v22a VALUES
  (1,   60), (2, -90), (3, 135), (4, 390), (5, NULL);

\echo '--- Аналог f1a на таблице T (2 + cosd(x) считает C) ---'
SELECT n, x,
       round(v22_cosd(x)::numeric, 10)                          AS "v22_cosd(x)",
       cosd(x)+2                              AS "cosd(x)+2 [встроенная]",
       round(f1a(x)::numeric, 10)                               AS "f1a(x)",
       f1a(x) = 2.0 + v22_cosd(x)                               AS "f1a = 2 + v22_cosd",
       round(f1a(x)::numeric, 10) = round((2.0 + cosd(x))::numeric, 10) AS "f1a = 2 + cosd"
  FROM t_lr5_v22a
 ORDER BY n;

\echo '--- f1a с константами ---'
SELECT f1a(0)   AS "f1a(0)=3",
       f1a(60)  AS "f1a(60)=2.5",
       f1a(180) AS "f1a(180)=1",
       f1a(NULL) IS NULL AS "f1a(NULL)=NULL";

\echo '--- Сравнение с исходной v22_cosd (v22.dll не менялась) ---'
SELECT v22_cosd(60)  AS "v22_cosd(60)",
       f1a(60)       AS "f1a(60) = 2 + v22_cosd(60)";

\echo '--- Ожидаемая ошибка: f1a(Infinity) ---'
\set ON_ERROR_STOP off
SELECT f1a('Infinity');
\set ON_ERROR_STOP on