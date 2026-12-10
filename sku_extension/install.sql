\set ON_ERROR_STOP on
\if :{?arg1}
    \set library :arg1
\endif
\if :{?library}
    CREATE OR REPLACE FUNCTION sales_catalog.normalize_sku(input text)
    RETURNS text
    AS :'library', 'sales_normalize_sku'
    LANGUAGE c IMMUTABLE STRICT PARALLEL SAFE;
\else
    \echo Укажите абсолютный путь к библиотеке через -v library=ПУТЬ
    DO $$ BEGIN RAISE EXCEPTION 'Missing library parameter'; END $$;
\endif
