INSERT INTO sales_operations.stock (store_id, product_id, on_hand, unit_price)
SELECT s."код", p."код", 1, 12.50
FROM public."МАГАЗИН" s
CROSS JOIN public."ТОВАР" p
WHERE NOT EXISTS (
    SELECT FROM sales_operations.stock x
    WHERE x.store_id = s."код" AND x.product_id = p."код"
)
ORDER BY s."код", p."код"
LIMIT 1
RETURNING store_id, product_id, unit_price;
