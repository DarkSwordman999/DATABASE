BEGIN;

CREATE SCHEMA sales_operations;

CREATE TABLE sales_operations.stock (
    store_id integer REFERENCES public."МАГАЗИН" ("код"),
    product_id integer REFERENCES public."ТОВАР" ("код"),
    on_hand integer NOT NULL CHECK (on_hand >= 0),
    unit_price numeric(12, 4) NOT NULL CHECK (unit_price >= 0),
    PRIMARY KEY (store_id, product_id)
);

CREATE TABLE sales_operations.sale (
    store_id integer,
    product_id integer NOT NULL,
    terminal_id text NOT NULL CHECK (btrim(terminal_id) <> ''),
    receipt_no text NOT NULL CHECK (btrim(receipt_no) <> ''),
    quantity integer NOT NULL CHECK (quantity > 0),
    unit_price numeric(12, 4) NOT NULL CHECK (unit_price >= 0),
    sold_at timestamptz NOT NULL DEFAULT clock_timestamp(),
    PRIMARY KEY (store_id, terminal_id, receipt_no),
    FOREIGN KEY (store_id, product_id)
        REFERENCES sales_operations.stock (store_id, product_id)
);

CREATE FUNCTION sales_operations.record_sale(
    p_store_id integer,
    p_product_id integer,
    p_terminal_id text,
    p_receipt_no text,
    p_quantity integer
) RETURNS numeric
LANGUAGE plpgsql
AS $$
DECLARE
    sale_price numeric(12, 4);
BEGIN
    IF p_quantity IS NULL OR p_quantity <= 0 THEN
        RAISE EXCEPTION 'Sale quantity must be positive' USING ERRCODE = '22023';
    END IF;

    UPDATE sales_operations.stock
       SET on_hand = on_hand - p_quantity
     WHERE store_id = p_store_id
       AND product_id = p_product_id
       AND on_hand >= p_quantity
    RETURNING unit_price INTO sale_price;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Insufficient stock' USING ERRCODE = 'P0001';
    END IF;

    INSERT INTO sales_operations.sale
        (store_id, product_id, terminal_id, receipt_no, quantity, unit_price)
    VALUES
        (p_store_id, p_product_id, p_terminal_id, p_receipt_no, p_quantity, sale_price);

    RETURN sale_price;
END;
$$;

COMMIT;
