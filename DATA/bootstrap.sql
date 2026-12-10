\set ON_ERROR_STOP on
BEGIN;
SET LOCAL search_path TO public, pg_catalog;

DO $$
BEGIN
    IF EXISTS (SELECT FROM pg_catalog.pg_tables WHERE schemaname = 'public') THEN
        RAISE EXCEPTION 'Initialize SALES in a database with an empty public schema';
    END IF;
END;
$$;

\ir create_tables
\ir load_data
COMMIT;
