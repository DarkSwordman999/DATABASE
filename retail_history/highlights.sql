-- Monthly sales, returns, and the share of returns among all transactions.
WITH monthly AS (
    SELECT date_trunc('month', "Transaction Date")::date AS month,
           sum("Number of Transactions") FILTER (WHERE NOT "Is Return") AS sales,
           sum("Number of Transactions") FILTER (WHERE "Is Return") AS returns
    FROM sales_retail.sales
    GROUP BY 1
)
SELECT month, sales, returns,
       round(100.0 * returns / nullif(sales + returns, 0), 1) AS return_pct
FROM monthly
ORDER BY month;

-- Number and share of sale transactions by pricing type.
WITH by_type AS (
    SELECT "Sales Type" AS sales_type, sum("Number of Transactions") AS transactions
    FROM sales_retail.sales
    WHERE NOT "Is Return"
    GROUP BY 1
)
SELECT sales_type, transactions,
       round(100.0 * transactions / sum(transactions) OVER (), 1) AS sales_pct
FROM by_type
ORDER BY transactions DESC;
