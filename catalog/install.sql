\set ON_ERROR_STOP on
BEGIN;

CREATE SCHEMA IF NOT EXISTS sales_catalog;

CREATE DOMAIN sales_catalog.dimension_mm AS integer CHECK (VALUE > 0);

CREATE FUNCTION sales_catalog.normalize_sku(input text)
RETURNS text
LANGUAGE sql IMMUTABLE STRICT PARALLEL SAFE
RETURN translate(btrim(input, E' \t'),
                 'abcdefghijklmnopqrstuvwxyz', 'ABCDEFGHIJKLMNOPQRSTUVWXYZ');

CREATE TABLE sales_catalog.packaging (
    product_id integer PRIMARY KEY
        REFERENCES public."ТОВАР" ("код") ON DELETE CASCADE,
    sku text NOT NULL UNIQUE,
    length_mm sales_catalog.dimension_mm NOT NULL,
    width_mm sales_catalog.dimension_mm NOT NULL,
    height_mm sales_catalog.dimension_mm NOT NULL,
    units_per_pack integer NOT NULL CHECK (units_per_pack > 0),
    CONSTRAINT packaging_sku_format
        CHECK (sku = sales_catalog.normalize_sku(sku) AND sku COLLATE "C" ~ '^[A-Z0-9][A-Z0-9._-]{0,63}$')
);

CREATE VIEW sales_catalog.packaging_metrics AS
SELECT p.product_id, t."наименование" AS product_name, p.sku, p.units_per_pack,
       p.length_mm::numeric * p.width_mm * p.height_mm AS volume_mm3
FROM sales_catalog.packaging AS p
JOIN public."ТОВАР" AS t ON t."код" = p.product_id;

CREATE TABLE sales_catalog.unit_conversion (
    product_id integer REFERENCES public."ТОВАР" ("код") ON DELETE CASCADE,
    source_unit text CHECK (source_unit <> ''),
    numerator integer NOT NULL CHECK (numerator > 0),
    denominator integer NOT NULL CHECK (denominator > 0),
    PRIMARY KEY (product_id, source_unit)
);

CREATE FUNCTION sales_catalog.to_stock_units(
    quantity bigint, ratio_numerator integer, ratio_denominator integer
) RETURNS bigint
LANGUAGE plpgsql IMMUTABLE STRICT PARALLEL SAFE AS $$
DECLARE
    scaled numeric;
BEGIN
    IF quantity < 0 OR ratio_numerator <= 0 OR ratio_denominator <= 0 THEN
        RAISE EXCEPTION 'Invalid quantity or conversion ratio' USING ERRCODE = '22023';
    END IF;
    scaled := quantity::numeric * ratio_numerator;
    IF mod(scaled, ratio_denominator) <> 0 THEN
        RAISE EXCEPTION 'Quantity does not convert to whole stock units' USING ERRCODE = '22023';
    END IF;
    RETURN div(scaled, ratio_denominator)::bigint;
END;
$$;

COMMIT;
