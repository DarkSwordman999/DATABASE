/*
 * ЛР5, вариант 22: аналог f1a - 2 + cosd(x), всё на C.
 * Отдельная DLL v22a.dll (свой PG_MODULE_MAGIC); v22.dll не трогается.
 * Точные значения для углов, кратных 60/90 градусам, как в v22_f1.c.
 */
#include "postgres.h"
#include "fmgr.h"
#include <math.h>

PG_MODULE_MAGIC;

#define PI_DEG (3.14159265358979323846 / 180.0)

static float8
cosd_value(float8 x)
{
    float8 a;

    if (isinf(x) || isnan(x))
        ereport(ERROR,
                (errcode(ERRCODE_NUMERIC_VALUE_OUT_OF_RANGE),
                 errmsg("f1a_plus2_cosd: аргумент вне допустимого диапазона")));

    a = fmod(x, 360.0);
    if (a < 0)
        a += 360.0;

    if (a == 0.0)                 return 1.0;
    if (a == 90.0 || a == 270.0)  return 0.0;
    if (a == 180.0)               return -1.0;
    if (a == 60.0 || a == 300.0)  return 0.5;
    if (a == 120.0 || a == 240.0) return -0.5;

    return cos(a * PI_DEG);
}

PGDLLEXPORT Datum f1a_plus2_cosd(PG_FUNCTION_ARGS);
PG_FUNCTION_INFO_V1(f1a_plus2_cosd);

Datum
f1a_plus2_cosd(PG_FUNCTION_ARGS)
{
    PG_RETURN_FLOAT8(2.0 + cosd_value(PG_GETARG_FLOAT8(0)));
}