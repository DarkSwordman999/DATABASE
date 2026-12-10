\set ON_ERROR_STOP on
BEGIN;

DO $$
DECLARE
    product integer;
    volume numeric;
    converted bigint;
BEGIN
    IF sales_catalog.normalize_sku(E' \tab-12.я\t ') IS DISTINCT FROM 'AB-12.я'
       OR sales_catalog.normalize_sku(NULL) IS NOT NULL THEN
        RAISE EXCEPTION 'SKU normalization failed';
    END IF;

    -- Reserve a temporary identifier without touching existing products.
    SELECT key FROM generate_series(-1000, -1) AS ids(key)
    WHERE NOT EXISTS (SELECT FROM public."ТОВАР" WHERE "код" = key)
    ORDER BY key LIMIT 1 INTO STRICT product;
    INSERT INTO public."ТОВАР" ("код", "наименование") VALUES (product, 'Проверка каталога');
    INSERT INTO sales_catalog.packaging
    VALUES (product, sales_catalog.normalize_sku(' sales-check-' || abs(product) || ' '),
            100, 200, 300, 6);

    SELECT volume_mm3 INTO STRICT volume FROM sales_catalog.packaging_metrics
    WHERE product_id = product;
    IF volume <> 6000000 THEN
        RAISE EXCEPTION 'Incorrect packaging volume: %', volume;
    END IF;
    BEGIN
        UPDATE sales_catalog.packaging SET height_mm = 0 WHERE product_id = product;
        RAISE EXCEPTION 'Zero height accepted';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        UPDATE sales_catalog.packaging SET sku = 'not normalized' WHERE product_id = product;
        RAISE EXCEPTION 'Invalid SKU accepted';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    INSERT INTO sales_catalog.unit_conversion VALUES (product, 'supplier-case', 3, 2);
    SELECT sales_catalog.to_stock_units(4, numerator, denominator) INTO STRICT converted
    FROM sales_catalog.unit_conversion WHERE product_id = product;
    IF converted <> 6 THEN
        RAISE EXCEPTION 'Incorrect stock quantity: %', converted;
    END IF;
    BEGIN
        PERFORM sales_catalog.to_stock_units(1, 3, 2);
        RAISE EXCEPTION 'Fractional stock quantity accepted';
    EXCEPTION WHEN invalid_parameter_value THEN NULL;
    END;
END;
$$;

ROLLBACK;
