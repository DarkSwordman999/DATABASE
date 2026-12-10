#include "postgres.h"
#include "fmgr.h"
#include "utils/builtins.h"
#include "varatt.h"

PG_MODULE_MAGIC;

PGDLLEXPORT Datum sales_normalize_sku(PG_FUNCTION_ARGS);
PG_FUNCTION_INFO_V1(sales_normalize_sku);

Datum
sales_normalize_sku(PG_FUNCTION_ARGS)
{
    text *input = PG_GETARG_TEXT_PP(0);
    const char *begin = VARDATA_ANY(input);
    int length = VARSIZE_ANY_EXHDR(input);
    const char *end = begin + length;
    text *output;
    char *value;

    while (begin < end && (*begin == ' ' || *begin == '\t'))
        begin++;
    while (end > begin && (end[-1] == ' ' || end[-1] == '\t'))
        end--;

    length = (int) (end - begin);
    output = cstring_to_text_with_len(begin, length);
    for (value = VARDATA(output); value < VARDATA(output) + length; value++)
    {
        if (*value >= 'a' && *value <= 'z')
            *value -= 'a' - 'A';
    }

    PG_FREE_IF_COPY(input, 0);
    PG_RETURN_TEXT_P(output);
}
