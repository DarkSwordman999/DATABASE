-- Project one verified historical store/SKU into the disposable SALES catalog.
-- The cashier scenario deliberately starts with one unit, regardless of the interval quantity.
WITH sample AS (
    SELECT s."Store" AS store, s."Product No" AS sku,
           s."Sales Amount" / s."Qty Sold" AS price
    FROM sales_retail.sales s
    WHERE s."Store" = 'STR-1006' AND s."Product No" = 'PROD-139867'
      AND s."Transaction Date" = DATE '2025-09-01'
      AND s."Sales Type" = 'Full Price' AND NOT s."Is Return" AND s."Qty Sold" = 1
      AND EXISTS (
          SELECT FROM sales_retail.inventory i
          WHERE i."Store" = s."Store" AND i."Product No" = s."Product No"
            AND i."Stock Status" = s."Sales Type"
            AND s."Transaction Date" BETWEEN i."Start Date" AND i."End Date"
      )
), store AS (
    INSERT INTO public."МАГАЗИН" ("код", "название")
    SELECT (SELECT coalesce(max("код"), 0) + 1 FROM public."МАГАЗИН"), store
    FROM sample
    RETURNING "код"
), product AS (
    INSERT INTO public."ТОВАР" ("код", "наименование")
    SELECT (SELECT coalesce(max("код"), 0) + 1 FROM public."ТОВАР"), sku
    FROM sample
    RETURNING "код"
)
INSERT INTO sales_operations.stock (store_id, product_id, on_hand, unit_price)
SELECT store."код", product."код", 1, sample.price
FROM sample CROSS JOIN store CROSS JOIN product
RETURNING store_id, product_id, unit_price;
