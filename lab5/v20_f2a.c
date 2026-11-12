/*
 * ЛР5, вариант 20: аналог f2a - ALLTRIM + фигурные скобки { }, всё на C.
 * Отдельная DLL v20a.dll (свой PG_MODULE_MAGIC); v20.dll не трогается.
 * Пробел и tab - однобайтовые, байты UTF-8 >= 0x80, побайтовый просмотр корректен.
 */
#include "postgres.h"
#include "fmgr.h"
#include "varatt.h"
#include "utils/builtins.h"

PG_MODULE_MAGIC;

static int
is_sep(char c)
{
    return c == ' ' || c == '\t';
}

PGDLLEXPORT Datum f2a_brackets(PG_FUNCTION_ARGS);
PG_FUNCTION_INFO_V1(f2a_brackets);

Datum
f2a_brackets(PG_FUNCTION_ARGS)
{
    VarChar    *arg = PG_GETARG_VARCHAR_PP(0);
    const char *s = VARDATA_ANY(arg);
    int         len = VARSIZE_ANY_EXHDR(arg);
    int         begin = 0;
    int         end = len;
    int         core;
    char       *buf;
    text       *res;

    while (begin < end && is_sep(s[begin]))
        begin++;
    while (end > begin && is_sep(s[end - 1]))
        end--;
    core = end - begin;

    buf = (char *) palloc(core + 2);
    buf[0] = '{';
    if (core > 0)
        memcpy(buf + 1, s + begin, core);
    buf[core + 1] = '}';

    res = cstring_to_text_with_len(buf, core + 2);
    pfree(buf);
    PG_RETURN_VARCHAR_P((VarChar *) res);
}