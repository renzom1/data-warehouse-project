/*
Feeds the Power BI page reports/key_findings.pbix.
Database: DataWarehouse_Test.
Grain: one row per order line, 2011-2013. The year comes from the order-level
date, the earliest order_date of the order (decision 7.2 in docs/decisions.md).
*/
SELECT order_number, CAST(YEAR(order_dt) AS VARCHAR(4)) AS order_year,
       category, order_type, sales_amount, quantity
FROM (
    SELECT f.order_number, p.category, f.sales_amount, f.quantity,
           MIN(f.order_date) OVER (PARTITION BY f.order_number) AS order_dt,
           CASE WHEN MAX(CASE WHEN p.category = 'Bikes' THEN 1 ELSE 0 END)
                     OVER (PARTITION BY f.order_number) = 1
                THEN 'With a bike' ELSE 'Without a bike' END AS order_type
    FROM gold.fact_sales f
    LEFT JOIN gold.dim_products p ON p.product_key = f.product_key
) t
WHERE order_dt >= '20110101' AND order_dt < '20140101'
