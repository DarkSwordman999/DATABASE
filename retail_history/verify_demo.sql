SELECT count(*) FROM sales_retail.sales;
SELECT count(*) FROM sales_retail.inventory;
SELECT count(*) FROM (
    SELECT "Store", "Product No" FROM sales_retail.sales
    INTERSECT
    SELECT "Store", "Product No" FROM sales_retail.inventory
) AS matched_store_products;
