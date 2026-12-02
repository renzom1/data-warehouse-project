/*
===============================================================================
ANALYSIS 06 - DEMOGRAPHICS (Q6)
===============================================================================
Business question:
    How do customers compare by gender, marital status and age at first order
    in the share that are Bike customers, within each country, and how does
    order value compare by gender and marital status within each customer
    group and country? The analysis is descriptive. It makes no causal claim
    and no profiling claim: it never says that an attribute makes a customer
    buy more, less or something else, and it names no segment.

Data required:
    gold.fact_sales: order_number, customer_key, product_key, order_date,
                     sales_amount, quantity.
    gold.dim_customers: customer_key -> customer_id, gender, marital_status,
                        birthdate, country. Joined ONCE per section, on an
                        aggregate of one row per customer (18,484 rows), never
                        on the 60 thousand lines (Known pitfalls). customer_key
                        is never reported or hardcoded.
    gold.dim_products: product_key -> category (295 current versions; small).

Grain:
    - Base grain: one row of gold.fact_sales (an order line).
    - Lines are collapsed once to one row per order (CTE o), then to one row
      per customer (CTE cu); only then is gold.dim_customers joined (CTE cc).
      The three attributes are unpivoted with CROSS APPLY (VALUES ...) so that
      cc is referenced once.
    - Sections: A customers by attribute (A1 counts by basis and group, with
      the exact ages of the flag band; A2 country composition of each value);
      B Bike share by attribute value within each country (B1 cells, B2 pairs
      by country, B3 summary); D 2013 AOV within each country and customer
      group (D1 cells, D2 pairs by country, D3 summary); E control totals.
      There is no section C (the plan's scope cut; see analysis/06_plan.md).

Definitions (decisions 7.1, 7.2, 7.3, 7.8, 7.10, 7.11 and 7.12 in
docs/decisions.md; plan in analysis/06_plan.md):
    - Order date = MIN(order_date) over the order (7.2). First order date of a
      customer = the earliest order-level date; NULL for the 2 customers with
      no dated order.
    - Customer group (7.10): Bike customer = at least one dated order with a
      Bike line; No bikes customer = every other customer.
    - Bases for section B: 'whole data' (every customer, 18,484) and 'active
      in 2013' (customers with at least one order dated in 2013, 17,427).
    - Gender: as stored in gold.dim_customers; the stored 'n/a' is reported as
      'N/A' (7.12): its own category, never imputed, never interpreted.
    - Age at first order: exact completed years between birthdate and the
      first order date (DATEDIFF(year) minus 1 if the birthday has not been
      reached on that date).
    - Age bands, in this order: under 30; 30-39; 40-49; 50-59; 60-69; 70-89;
      'birthdate before 1924 (data-quality flag)' (defined by the birthdate,
      the 15 customers of 7.3, whatever their computed age); 'Unknown: no
      birthdate'; 'No dated order' (no first order date, so no age). A tenth
      row, '90+ outside the flag', must be empty (section E).
    - Bike share = Bike customers / customers of the cell (currency-free).
    - Revenue = SUM(sales_amount) (currency unknown). Order = distinct
      order_number. AOV = revenue / orders, 2013, within one country and one
      customer group. Revenue per customer is printed and NOT read (it is
      orders per customer x AOV and carries the start-month effect).
    - READING RULE (declared before the run). Every comparison is read only
      within one named country (7.11). Rows pooled across countries are
      printed as context and not read; pooled AOVs carry the flag 'mixes
      countries, comparable only if amounts are in one currency, which the
      data cannot show'. Country 'N/A' is printed, is not a country and is
      not in n. AOV by age band is printed and not interpreted.
    - SUMMARY RULE 'k of n + range' (fixed before the run). For each pair
      (Female vs Male; Married vs Single; each pair of adjacent age bands, B
      only) and each basis (B) or customer group (D): the sign of the
      difference (second value minus first) in each named country where both
      cells pass the minimum; n = number of such countries (N/A excluded);
      next to it the range across those countries of the absolute difference
      (percentage points, B only) and of the relative difference (%). For AOV
      the absolute difference is printed per country, but its range across
      countries is not computed (amounts may be in different currencies).
      Adjacent age bands are consecutive in the band order; a band that fails
      the minimum does not make its neighbours adjacent.
    - Minimum sizes (Q6-specific, declared before the run, not part of
      decision 7; reason: sensitivity, since the data are the population):
        * B cell (value x country x basis): at least 100 customers.
        * D cell (value x country x group): at least 100 orders and at least
          100 customers.
        * Cells below the minimum are printed with 'not interpreted', never
          dropped. Flag and missing rows are never interpreted.
        * 'Most' rule: if 4 or more of the six named countries fail the
          minimum for a gender or marital-status pair, that pair is not
          summarized and work stops for the author before findings. An
          adjacent age pair failing in 4 or more countries is 'not
          summarized' with no stop.

Method:
    One chain per section: lines -> order (o) -> customer (cu) -> join to
    gold.dim_customers once (cc; a local HASH join hint on that join, because
    a query-level OPTION (HASH JOIN) cannot be combined with the CROSS APPLY
    unpivot) -> unpivot -> GROUPING SETS / window functions (LAG for the
    pairs). Every CTE built on the Gold views is referenced once (CLAUDE.md,
    Known pitfalls). No temp tables or other objects.

Caveats:
    - Attributes are a snapshot at an unknown extraction date (as country in
      7.11); marital status may have changed; age is exact only if the
      birthdate is right; gender comes from CRM with an ERP fallback
      (decision 3).
    - Age is measured at the first order: for customers whose first order is
      before 2013 the band can be up to about 2 years younger than their age
      in 2013.
    - The pooled whole-data split of each attribute by customer group was seen
      before the plan (counts only, pooled across countries); the by-country
      reading, the 2013-active basis and section D are new.
    - Attributes overlap (for example age and marital status) and nothing here
      separates them. The data are the population of this extract;
      differences are described, not tested. No causal claim.
    - AOV is not stratified by start period; a within-country AOV difference
      may coincide with a different start composition, which is not shown.

Control totals (section E): lines 60,398 / orders 27,659 / revenue
    29,356,250 / units 60,423 / customers 18,484 after the join; customer_key
    to customer_id 1:1; the gender, marital-status and age-band partitions add
    to 18,484 (whole data) and 17,427 (active in 2013); gender N/A = 15; flag
    band = 15 = birthdates before 1924; Unknown: no birthdate = 16; No dated
    order = 2, overlap 0; nobody outside the flag is 90+; customer groups
    9,132 / 9,352, overlap 0; active customers 2,216 / 3,255 / 17,427 and
    8,583 / 8,844 in 2013 (Q4 sections A and C1); 2013 orders 21,287 and
    revenue 16,349,836 (Q1 section A) in the gender and marital partitions.

Read-only: SELECT statements only.
Run:
    scripts\run_analysis.ps1 -Script analysis\06_demographics.sql -DatabaseName DataWarehouse_Test
    (or: sqlcmd -S <server> -E -C -b -W -s "|" -v DatabaseName="DataWarehouse_Test" -i analysis\06_demographics.sql)
===============================================================================
*/

USE [$(DatabaseName)];
GO

SET NOCOUNT ON;
GO


/*
===============================================================================
A. CUSTOMERS BY ATTRIBUTE
===============================================================================
A1: customers by gender, marital status and age band: whole data and active in
2011, 2012 and 2013, each split by customer group (7.10). In 2011 and 2012
every active customer is a Bike customer (Q4 section C1); those years appear
here only as counts. Flag and missing rows are marked.
A1b: exact age at first order of the 15 customers of the flag band (minimum
and maximum) and the maximum exact age of all other customers with an age.
A2: country composition of each attribute value on both bases (share of the
value's customers in each country and N/A).
*/

PRINT '--- A1. CUSTOMERS BY ATTRIBUTE VALUE, BASIS AND CUSTOMER GROUP ---';

WITH o AS (
    SELECT
        f.order_number,
        MAX(f.customer_key)                                   AS customer_key,
        MIN(f.order_date)                                     AS order_dt,
        SUM(CAST(f.sales_amount AS BIGINT))                   AS revenue,
        SUM(CASE WHEN p.category = 'Bikes' THEN 1 ELSE 0 END) AS bike_lines
    FROM gold.fact_sales f
    LEFT JOIN gold.dim_products p ON p.product_key = f.product_key
    GROUP BY f.order_number
),
cu AS (
    SELECT
        customer_key,
        MIN(order_dt)                                                          AS first_dt,
        MAX(CASE WHEN order_dt IS NOT NULL AND bike_lines > 0 THEN 1 ELSE 0 END) AS is_bike,
        MAX(CASE WHEN YEAR(order_dt) = 2011 THEN 1 ELSE 0 END)                 AS act_2011,
        MAX(CASE WHEN YEAR(order_dt) = 2012 THEN 1 ELSE 0 END)                 AS act_2012,
        MAX(CASE WHEN YEAR(order_dt) = 2013 THEN 1 ELSE 0 END)                 AS act_2013
    FROM o
    GROUP BY customer_key
),
cc AS (
    SELECT
        cu.is_bike, cu.act_2011, cu.act_2012, cu.act_2013,
        CASE WHEN c.gender IS NULL THEN '(NULL)' WHEN c.gender = 'n/a' THEN 'N/A' ELSE c.gender END AS gender,
        CASE c.gender WHEN 'Female' THEN 1 WHEN 'Male' THEN 2 WHEN 'n/a' THEN 3 ELSE 4 END          AS g_ord,
        ISNULL(c.marital_status, '(NULL)')                                                          AS marital_status,
        CASE c.marital_status WHEN 'Married' THEN 1 WHEN 'Single' THEN 2 ELSE 3 END                 AS m_ord,
        bo.band_order
    FROM cu
    LEFT HASH JOIN gold.dim_customers c ON c.customer_key = cu.customer_key
    CROSS APPLY (SELECT CASE WHEN c.birthdate IS NULL OR cu.first_dt IS NULL THEN NULL
                             ELSE DATEDIFF(year, c.birthdate, cu.first_dt)
                                  - CASE WHEN DATEADD(year, DATEDIFF(year, c.birthdate, cu.first_dt), c.birthdate) > cu.first_dt THEN 1 ELSE 0 END
                        END AS age) ag
    CROSS APPLY (SELECT CASE WHEN cu.first_dt IS NULL THEN 9
                             WHEN c.birthdate IS NULL THEN 8
                             WHEN c.birthdate < '19240101' THEN 7
                             WHEN ag.age < 30 THEN 1 WHEN ag.age < 40 THEN 2 WHEN ag.age < 50 THEN 3
                             WHEN ag.age < 60 THEN 4 WHEN ag.age < 70 THEN 5 WHEN ag.age < 90 THEN 6
                             ELSE 10 END AS band_order) bo
),
v AS (
    SELECT u.attr_order, u.attribute, u.value_order, cc.is_bike, cc.act_2011, cc.act_2012, cc.act_2013,
           CASE WHEN u.attr_order = 1 THEN cc.gender
                WHEN u.attr_order = 2 THEN cc.marital_status
                ELSE CASE cc.band_order WHEN 1 THEN 'under 30' WHEN 2 THEN '30-39' WHEN 3 THEN '40-49'
                                        WHEN 4 THEN '50-59' WHEN 5 THEN '60-69' WHEN 6 THEN '70-89'
                                        WHEN 7 THEN 'birthdate before 1924 (data-quality flag)'
                                        WHEN 8 THEN 'Unknown: no birthdate' WHEN 9 THEN 'No dated order'
                                        ELSE '90+ outside the flag (must be 0)' END END AS value
    FROM cc
    CROSS APPLY (VALUES (1, 'gender', cc.g_ord), (2, 'marital status', cc.m_ord), (3, 'age band', cc.band_order))
                AS u(attr_order, attribute, value_order)
)
SELECT
    attribute,
    CASE WHEN GROUPING(value) = 1 THEN 'TOTAL' ELSE value END                AS value,
    CASE WHEN GROUPING(value) = 1 THEN ''
         WHEN (attr_order IN (1, 2) AND MIN(value_order) <= 2) OR (attr_order = 3 AND MIN(value_order) <= 6) THEN ''
         ELSE 'flag or missing row (never interpreted)' END                  AS value_note,
    COUNT(*)                                                                 AS customers_whole_data,
    SUM(is_bike)                                                             AS bike_whole_data,
    SUM(1 - is_bike)                                                         AS no_bikes_whole_data,
    SUM(act_2011)                                                            AS active_2011,
    SUM(act_2011 * is_bike)                                                  AS active_2011_bike,
    SUM(act_2012)                                                            AS active_2012,
    SUM(act_2012 * is_bike)                                                  AS active_2012_bike,
    SUM(act_2013)                                                            AS active_2013,
    SUM(act_2013 * is_bike)                                                  AS active_2013_bike,
    SUM(act_2013 * (1 - is_bike))                                            AS active_2013_no_bikes
FROM v
GROUP BY GROUPING SETS ((attr_order, attribute, value_order, value), (attr_order, attribute))
ORDER BY attr_order, GROUPING(value), MIN(value_order);
GO

PRINT '--- A1b. EXACT AGE AT FIRST ORDER: FLAG BAND AND EVERYONE ELSE ---';

WITH o AS (
    SELECT f.order_number, MAX(f.customer_key) AS customer_key, MIN(f.order_date) AS order_dt
    FROM gold.fact_sales f
    GROUP BY f.order_number
),
cu AS (
    SELECT customer_key, MIN(order_dt) AS first_dt
    FROM o
    GROUP BY customer_key
),
cc AS (
    SELECT
        CASE WHEN c.birthdate < '19240101' THEN 'birthdate before 1924 (data-quality flag)'
             ELSE 'all other customers with a birthdate and a dated order' END AS grp,
        DATEDIFF(year, c.birthdate, cu.first_dt)
          - CASE WHEN DATEADD(year, DATEDIFF(year, c.birthdate, cu.first_dt), c.birthdate) > cu.first_dt THEN 1 ELSE 0 END AS age,
        DATEDIFF(year, c.birthdate, cu.first_dt)                            AS calendar_year_difference
    FROM cu
    INNER HASH JOIN gold.dim_customers c ON c.customer_key = cu.customer_key
    WHERE c.birthdate IS NOT NULL AND cu.first_dt IS NOT NULL
)
SELECT
    grp                                                                      AS customers,
    COUNT(*)                                                                 AS n,
    MIN(age)                                                                 AS min_exact_age,
    MAX(age)                                                                 AS max_exact_age,
    MIN(calendar_year_difference)                                            AS min_calendar_year_difference,
    SUM(CASE WHEN age >= 90 THEN 1 ELSE 0 END)                               AS customers_90_or_older_exact,
    SUM(CASE WHEN age = 89 THEN 1 ELSE 0 END)                                AS customers_aged_89_exact
FROM cc
GROUP BY grp
ORDER BY grp DESC;
GO

PRINT '--- A2. COUNTRY COMPOSITION OF EACH ATTRIBUTE VALUE (WHOLE DATA AND ACTIVE IN 2013) ---';

WITH o AS (
    SELECT
        f.order_number,
        MAX(f.customer_key)                                   AS customer_key,
        MIN(f.order_date)                                     AS order_dt
    FROM gold.fact_sales f
    GROUP BY f.order_number
),
cu AS (
    SELECT
        customer_key,
        MIN(order_dt)                                                          AS first_dt,
        MAX(CASE WHEN YEAR(order_dt) = 2013 THEN 1 ELSE 0 END)                 AS act_2013
    FROM o
    GROUP BY customer_key
),
cc AS (
    SELECT
        cu.act_2013,
        CASE WHEN c.customer_key IS NULL THEN '(no dimension row)' ELSE ISNULL(c.country, '(NULL country)') END AS country,
        CASE WHEN c.gender IS NULL THEN '(NULL)' WHEN c.gender = 'n/a' THEN 'N/A' ELSE c.gender END AS gender,
        CASE c.gender WHEN 'Female' THEN 1 WHEN 'Male' THEN 2 WHEN 'n/a' THEN 3 ELSE 4 END          AS g_ord,
        ISNULL(c.marital_status, '(NULL)')                                                          AS marital_status,
        CASE c.marital_status WHEN 'Married' THEN 1 WHEN 'Single' THEN 2 ELSE 3 END                 AS m_ord,
        bo.band_order
    FROM cu
    LEFT HASH JOIN gold.dim_customers c ON c.customer_key = cu.customer_key
    CROSS APPLY (SELECT CASE WHEN c.birthdate IS NULL OR cu.first_dt IS NULL THEN NULL
                             ELSE DATEDIFF(year, c.birthdate, cu.first_dt)
                                  - CASE WHEN DATEADD(year, DATEDIFF(year, c.birthdate, cu.first_dt), c.birthdate) > cu.first_dt THEN 1 ELSE 0 END
                        END AS age) ag
    CROSS APPLY (SELECT CASE WHEN cu.first_dt IS NULL THEN 9
                             WHEN c.birthdate IS NULL THEN 8
                             WHEN c.birthdate < '19240101' THEN 7
                             WHEN ag.age < 30 THEN 1 WHEN ag.age < 40 THEN 2 WHEN ag.age < 50 THEN 3
                             WHEN ag.age < 60 THEN 4 WHEN ag.age < 70 THEN 5 WHEN ag.age < 90 THEN 6
                             ELSE 10 END AS band_order) bo
),
v AS (
    SELECT u.attr_order, u.attribute, u.value_order, cc.country, cc.act_2013,
           CASE WHEN u.attr_order = 1 THEN cc.gender
                WHEN u.attr_order = 2 THEN cc.marital_status
                ELSE CASE cc.band_order WHEN 1 THEN 'under 30' WHEN 2 THEN '30-39' WHEN 3 THEN '40-49'
                                        WHEN 4 THEN '50-59' WHEN 5 THEN '60-69' WHEN 6 THEN '70-89'
                                        WHEN 7 THEN 'birthdate before 1924 (data-quality flag)'
                                        WHEN 8 THEN 'Unknown: no birthdate' WHEN 9 THEN 'No dated order'
                                        ELSE '90+ outside the flag (must be 0)' END END AS value
    FROM cc
    CROSS APPLY (VALUES (1, 'gender', cc.g_ord), (2, 'marital status', cc.m_ord), (3, 'age band', cc.band_order))
                AS u(attr_order, attribute, value_order)
),
g AS (
    SELECT attr_order, attribute, value_order, value, country,
           COUNT(*)      AS customers_whole_data,
           SUM(act_2013) AS active_2013
    FROM v
    GROUP BY attr_order, attribute, value_order, value, country
)
SELECT
    attribute,
    value,
    country,
    CASE WHEN country = 'N/A' THEN 'not a country' ELSE '' END               AS country_note,
    customers_whole_data,
    CAST(100.0 * customers_whole_data / NULLIF(SUM(customers_whole_data) OVER (PARTITION BY attr_order, value_order), 0) AS DECIMAL(5,1)) AS share_of_value_whole_data_pct,
    active_2013,
    CAST(100.0 * active_2013 / NULLIF(SUM(active_2013) OVER (PARTITION BY attr_order, value_order), 0) AS DECIMAL(5,1)) AS share_of_value_active_2013_pct
FROM g
ORDER BY attr_order, value_order, CASE WHEN country = 'N/A' THEN 1 ELSE 0 END, country;
GO


/*
===============================================================================
B. BIKE SHARE BY ATTRIBUTE VALUE WITHIN EACH COUNTRY
===============================================================================
Currency-free. Bike share = Bike customers / customers of the cell, on two
bases (whole data; active in 2013). Read only within a named country; the
'ALL COUNTRIES' rows are context. The pooled whole-data split was seen before
the plan (counts, pooled across countries); the by-country reading and the
2013-active basis are new.
B1: the cells. B2: each pair by country (difference = second value minus
first: Male - Female, Single - Married, older band - younger band). B3: the
'k of n + range' summary per pair and basis, with the 'most' rule.
*/

PRINT '--- B1. BIKE SHARE BY ATTRIBUTE VALUE AND COUNTRY (WHOLE DATA AND ACTIVE IN 2013) ---';
PRINT 'ALL COUNTRIES rows: context, pooled across countries, not read. Whole-data pooled split was seen before the plan.';

WITH o AS (
    SELECT
        f.order_number,
        MAX(f.customer_key)                                   AS customer_key,
        MIN(f.order_date)                                     AS order_dt,
        SUM(CASE WHEN p.category = 'Bikes' THEN 1 ELSE 0 END) AS bike_lines
    FROM gold.fact_sales f
    LEFT JOIN gold.dim_products p ON p.product_key = f.product_key
    GROUP BY f.order_number
),
cu AS (
    SELECT
        customer_key,
        MIN(order_dt)                                                          AS first_dt,
        MAX(CASE WHEN order_dt IS NOT NULL AND bike_lines > 0 THEN 1 ELSE 0 END) AS is_bike,
        MAX(CASE WHEN YEAR(order_dt) = 2013 THEN 1 ELSE 0 END)                 AS act_2013
    FROM o
    GROUP BY customer_key
),
cc AS (
    SELECT
        cu.is_bike, cu.act_2013,
        CASE WHEN c.customer_key IS NULL THEN '(no dimension row)' ELSE ISNULL(c.country, '(NULL country)') END AS country,
        CASE WHEN c.gender IS NULL THEN '(NULL)' WHEN c.gender = 'n/a' THEN 'N/A' ELSE c.gender END AS gender,
        CASE c.gender WHEN 'Female' THEN 1 WHEN 'Male' THEN 2 WHEN 'n/a' THEN 3 ELSE 4 END          AS g_ord,
        ISNULL(c.marital_status, '(NULL)')                                                          AS marital_status,
        CASE c.marital_status WHEN 'Married' THEN 1 WHEN 'Single' THEN 2 ELSE 3 END                 AS m_ord,
        bo.band_order
    FROM cu
    LEFT HASH JOIN gold.dim_customers c ON c.customer_key = cu.customer_key
    CROSS APPLY (SELECT CASE WHEN c.birthdate IS NULL OR cu.first_dt IS NULL THEN NULL
                             ELSE DATEDIFF(year, c.birthdate, cu.first_dt)
                                  - CASE WHEN DATEADD(year, DATEDIFF(year, c.birthdate, cu.first_dt), c.birthdate) > cu.first_dt THEN 1 ELSE 0 END
                        END AS age) ag
    CROSS APPLY (SELECT CASE WHEN cu.first_dt IS NULL THEN 9
                             WHEN c.birthdate IS NULL THEN 8
                             WHEN c.birthdate < '19240101' THEN 7
                             WHEN ag.age < 30 THEN 1 WHEN ag.age < 40 THEN 2 WHEN ag.age < 50 THEN 3
                             WHEN ag.age < 60 THEN 4 WHEN ag.age < 70 THEN 5 WHEN ag.age < 90 THEN 6
                             ELSE 10 END AS band_order) bo
),
v AS (
    SELECT u.attr_order, u.attribute, u.value_order, bs.basis_order, bs.basis, cc.country, cc.is_bike,
           CASE WHEN (u.attr_order IN (1, 2) AND u.value_order <= 2) OR (u.attr_order = 3 AND u.value_order <= 6) THEN 1 ELSE 0 END AS is_real,
           CASE WHEN u.attr_order = 1 THEN cc.gender
                WHEN u.attr_order = 2 THEN cc.marital_status
                ELSE CASE cc.band_order WHEN 1 THEN 'under 30' WHEN 2 THEN '30-39' WHEN 3 THEN '40-49'
                                        WHEN 4 THEN '50-59' WHEN 5 THEN '60-69' WHEN 6 THEN '70-89'
                                        WHEN 7 THEN 'birthdate before 1924 (data-quality flag)'
                                        WHEN 8 THEN 'Unknown: no birthdate' WHEN 9 THEN 'No dated order'
                                        ELSE '90+ outside the flag (must be 0)' END END AS value
    FROM cc
    CROSS APPLY (VALUES (1, 'gender', cc.g_ord), (2, 'marital status', cc.m_ord), (3, 'age band', cc.band_order))
                AS u(attr_order, attribute, value_order)
    CROSS APPLY (VALUES (1, 'whole data', 1), (2, 'active in 2013', cc.act_2013)) AS bs(basis_order, basis, in_basis)
    WHERE bs.in_basis = 1
),
g AS (
    SELECT attr_order, attribute, value_order, value, is_real, basis_order, basis,
           CASE WHEN GROUPING(country) = 1 THEN 'ALL COUNTRIES' ELSE country END AS country,
           COUNT(*)     AS customers,
           SUM(is_bike) AS bike_customers
    FROM v
    GROUP BY GROUPING SETS ((attr_order, attribute, value_order, value, is_real, basis_order, basis, country),
                            (attr_order, attribute, value_order, value, is_real, basis_order, basis))
)
SELECT
    attribute,
    basis,
    value,
    country,
    customers,
    bike_customers,
    customers - bike_customers                                               AS no_bikes_customers,
    CAST(100.0 * bike_customers / NULLIF(customers, 0) AS DECIMAL(5,1))      AS bike_share_pct,
    CASE WHEN country = 'ALL COUNTRIES' THEN 'context (pooled across countries, not read)'
         WHEN country = 'N/A' THEN 'not a country (not read)'
         WHEN is_real = 0 THEN 'not interpreted (flag or missing row)'
         WHEN customers >= 100 THEN 'interpreted'
         ELSE 'not interpreted (<100 customers)' END                        AS reading
FROM g
ORDER BY attr_order, basis_order, value_order,
         CASE WHEN country = 'ALL COUNTRIES' THEN 0 WHEN country = 'N/A' THEN 2 ELSE 1 END, country;
GO

PRINT '--- B2. BIKE SHARE PAIRS BY COUNTRY (DIFFERENCE = SECOND VALUE MINUS FIRST) ---';

WITH o AS (
    SELECT
        f.order_number,
        MAX(f.customer_key)                                   AS customer_key,
        MIN(f.order_date)                                     AS order_dt,
        SUM(CASE WHEN p.category = 'Bikes' THEN 1 ELSE 0 END) AS bike_lines
    FROM gold.fact_sales f
    LEFT JOIN gold.dim_products p ON p.product_key = f.product_key
    GROUP BY f.order_number
),
cu AS (
    SELECT
        customer_key,
        MIN(order_dt)                                                          AS first_dt,
        MAX(CASE WHEN order_dt IS NOT NULL AND bike_lines > 0 THEN 1 ELSE 0 END) AS is_bike,
        MAX(CASE WHEN YEAR(order_dt) = 2013 THEN 1 ELSE 0 END)                 AS act_2013
    FROM o
    GROUP BY customer_key
),
cc AS (
    SELECT
        cu.is_bike, cu.act_2013,
        CASE WHEN c.customer_key IS NULL THEN '(no dimension row)' ELSE ISNULL(c.country, '(NULL country)') END AS country,
        CASE WHEN c.gender IS NULL THEN '(NULL)' WHEN c.gender = 'n/a' THEN 'N/A' ELSE c.gender END AS gender,
        CASE c.gender WHEN 'Female' THEN 1 WHEN 'Male' THEN 2 WHEN 'n/a' THEN 3 ELSE 4 END          AS g_ord,
        ISNULL(c.marital_status, '(NULL)')                                                          AS marital_status,
        CASE c.marital_status WHEN 'Married' THEN 1 WHEN 'Single' THEN 2 ELSE 3 END                 AS m_ord,
        bo.band_order
    FROM cu
    LEFT HASH JOIN gold.dim_customers c ON c.customer_key = cu.customer_key
    CROSS APPLY (SELECT CASE WHEN c.birthdate IS NULL OR cu.first_dt IS NULL THEN NULL
                             ELSE DATEDIFF(year, c.birthdate, cu.first_dt)
                                  - CASE WHEN DATEADD(year, DATEDIFF(year, c.birthdate, cu.first_dt), c.birthdate) > cu.first_dt THEN 1 ELSE 0 END
                        END AS age) ag
    CROSS APPLY (SELECT CASE WHEN cu.first_dt IS NULL THEN 9
                             WHEN c.birthdate IS NULL THEN 8
                             WHEN c.birthdate < '19240101' THEN 7
                             WHEN ag.age < 30 THEN 1 WHEN ag.age < 40 THEN 2 WHEN ag.age < 50 THEN 3
                             WHEN ag.age < 60 THEN 4 WHEN ag.age < 70 THEN 5 WHEN ag.age < 90 THEN 6
                             ELSE 10 END AS band_order) bo
),
v AS (
    SELECT u.attr_order, u.attribute, u.value_order, bs.basis_order, bs.basis, cc.country, cc.is_bike,
           CASE WHEN u.attr_order = 1 THEN cc.gender
                WHEN u.attr_order = 2 THEN cc.marital_status
                ELSE CASE cc.band_order WHEN 1 THEN 'under 30' WHEN 2 THEN '30-39' WHEN 3 THEN '40-49'
                                        WHEN 4 THEN '50-59' WHEN 5 THEN '60-69' ELSE '70-89' END END AS value
    FROM cc
    CROSS APPLY (VALUES (1, 'gender', cc.g_ord), (2, 'marital status', cc.m_ord), (3, 'age band', cc.band_order))
                AS u(attr_order, attribute, value_order)
    CROSS APPLY (VALUES (1, 'whole data', 1), (2, 'active in 2013', cc.act_2013)) AS bs(basis_order, basis, in_basis)
    WHERE bs.in_basis = 1
      AND cc.country IN ('United States', 'Australia', 'United Kingdom', 'France', 'Germany', 'Canada')
      AND ((u.attr_order IN (1, 2) AND u.value_order <= 2) OR (u.attr_order = 3 AND u.value_order <= 6))
),
g AS (
    SELECT attr_order, attribute, value_order, value, basis_order, basis, country,
           COUNT(*) AS customers, SUM(is_bike) AS bike_customers,
           100.0 * SUM(is_bike) / COUNT(*) AS share
    FROM v
    GROUP BY attr_order, attribute, value_order, value, basis_order, basis, country
),
p AS (
    SELECT g.*,
           LAG(value_order) OVER (PARTITION BY attr_order, basis_order, country ORDER BY value_order) AS prev_order,
           LAG(value)       OVER (PARTITION BY attr_order, basis_order, country ORDER BY value_order) AS prev_value,
           LAG(customers)   OVER (PARTITION BY attr_order, basis_order, country ORDER BY value_order) AS prev_customers,
           LAG(share)       OVER (PARTITION BY attr_order, basis_order, country ORDER BY value_order) AS prev_share
    FROM g
)
SELECT
    attribute,
    basis,
    prev_value + ' vs ' + value                                              AS pair,
    country,
    prev_customers                                                           AS first_customers,
    customers                                                                AS second_customers,
    CAST(prev_share AS DECIMAL(5,1))                                         AS first_bike_share_pct,
    CAST(share AS DECIMAL(5,1))                                              AS second_bike_share_pct,
    CAST(share - prev_share AS DECIMAL(6,1))                                 AS difference_pp,
    CAST(100.0 * (share / NULLIF(prev_share, 0) - 1) AS DECIMAL(7,1))        AS relative_difference_pct,
    CASE WHEN prev_customers >= 100 AND customers >= 100 THEN 'both pass' ELSE 'not interpreted (<100 customers)' END AS minimum,
    CASE WHEN share > prev_share THEN 'higher for ' + value
         WHEN share < prev_share THEN 'higher for ' + prev_value
         ELSE 'equal' END                                                    AS direction
FROM p
WHERE prev_order = value_order - 1
ORDER BY attr_order, basis_order, value_order, country;
GO

PRINT '--- B3. BIKE SHARE: K OF N + RANGE BY PAIR AND BASIS (N = NAMED COUNTRIES WHERE BOTH CELLS PASS; N/A EXCLUDED) ---';

WITH o AS (
    SELECT
        f.order_number,
        MAX(f.customer_key)                                   AS customer_key,
        MIN(f.order_date)                                     AS order_dt,
        SUM(CASE WHEN p.category = 'Bikes' THEN 1 ELSE 0 END) AS bike_lines
    FROM gold.fact_sales f
    LEFT JOIN gold.dim_products p ON p.product_key = f.product_key
    GROUP BY f.order_number
),
cu AS (
    SELECT
        customer_key,
        MIN(order_dt)                                                          AS first_dt,
        MAX(CASE WHEN order_dt IS NOT NULL AND bike_lines > 0 THEN 1 ELSE 0 END) AS is_bike,
        MAX(CASE WHEN YEAR(order_dt) = 2013 THEN 1 ELSE 0 END)                 AS act_2013
    FROM o
    GROUP BY customer_key
),
cc AS (
    SELECT
        cu.is_bike, cu.act_2013,
        CASE WHEN c.customer_key IS NULL THEN '(no dimension row)' ELSE ISNULL(c.country, '(NULL country)') END AS country,
        CASE WHEN c.gender IS NULL THEN '(NULL)' WHEN c.gender = 'n/a' THEN 'N/A' ELSE c.gender END AS gender,
        CASE c.gender WHEN 'Female' THEN 1 WHEN 'Male' THEN 2 WHEN 'n/a' THEN 3 ELSE 4 END          AS g_ord,
        ISNULL(c.marital_status, '(NULL)')                                                          AS marital_status,
        CASE c.marital_status WHEN 'Married' THEN 1 WHEN 'Single' THEN 2 ELSE 3 END                 AS m_ord,
        bo.band_order
    FROM cu
    LEFT HASH JOIN gold.dim_customers c ON c.customer_key = cu.customer_key
    CROSS APPLY (SELECT CASE WHEN c.birthdate IS NULL OR cu.first_dt IS NULL THEN NULL
                             ELSE DATEDIFF(year, c.birthdate, cu.first_dt)
                                  - CASE WHEN DATEADD(year, DATEDIFF(year, c.birthdate, cu.first_dt), c.birthdate) > cu.first_dt THEN 1 ELSE 0 END
                        END AS age) ag
    CROSS APPLY (SELECT CASE WHEN cu.first_dt IS NULL THEN 9
                             WHEN c.birthdate IS NULL THEN 8
                             WHEN c.birthdate < '19240101' THEN 7
                             WHEN ag.age < 30 THEN 1 WHEN ag.age < 40 THEN 2 WHEN ag.age < 50 THEN 3
                             WHEN ag.age < 60 THEN 4 WHEN ag.age < 70 THEN 5 WHEN ag.age < 90 THEN 6
                             ELSE 10 END AS band_order) bo
),
v AS (
    SELECT u.attr_order, u.attribute, u.value_order, bs.basis_order, bs.basis, cc.country, cc.is_bike,
           CASE WHEN u.attr_order = 1 THEN cc.gender
                WHEN u.attr_order = 2 THEN cc.marital_status
                ELSE CASE cc.band_order WHEN 1 THEN 'under 30' WHEN 2 THEN '30-39' WHEN 3 THEN '40-49'
                                        WHEN 4 THEN '50-59' WHEN 5 THEN '60-69' ELSE '70-89' END END AS value
    FROM cc
    CROSS APPLY (VALUES (1, 'gender', cc.g_ord), (2, 'marital status', cc.m_ord), (3, 'age band', cc.band_order))
                AS u(attr_order, attribute, value_order)
    CROSS APPLY (VALUES (1, 'whole data', 1), (2, 'active in 2013', cc.act_2013)) AS bs(basis_order, basis, in_basis)
    WHERE bs.in_basis = 1
      AND cc.country IN ('United States', 'Australia', 'United Kingdom', 'France', 'Germany', 'Canada')
      AND ((u.attr_order IN (1, 2) AND u.value_order <= 2) OR (u.attr_order = 3 AND u.value_order <= 6))
),
g AS (
    SELECT attr_order, attribute, value_order, value, basis_order, basis, country,
           COUNT(*) AS customers,
           100.0 * SUM(is_bike) / COUNT(*) AS share
    FROM v
    GROUP BY attr_order, attribute, value_order, value, basis_order, basis, country
),
p AS (
    SELECT g.*,
           LAG(value_order) OVER (PARTITION BY attr_order, basis_order, country ORDER BY value_order) AS prev_order,
           LAG(value)       OVER (PARTITION BY attr_order, basis_order, country ORDER BY value_order) AS prev_value,
           LAG(customers)   OVER (PARTITION BY attr_order, basis_order, country ORDER BY value_order) AS prev_customers,
           LAG(share)       OVER (PARTITION BY attr_order, basis_order, country ORDER BY value_order) AS prev_share
    FROM g
),
q AS (
    SELECT attr_order, attribute, basis_order, basis, value_order AS pair_order,
           prev_value AS first_value, value AS second_value,
           CASE WHEN prev_customers >= 100 AND customers >= 100 THEN 1 ELSE 0 END AS both_pass,
           share - prev_share                                                       AS diff_pp,
           100.0 * (share / NULLIF(prev_share, 0) - 1)                              AS rel_pct
    FROM p
    WHERE prev_order = value_order - 1
),
s AS (
    SELECT attr_order, attribute, basis_order, basis, pair_order, first_value, second_value,
           SUM(both_pass)                                                          AS n,
           SUM(CASE WHEN both_pass = 1 AND diff_pp < 0 THEN 1 ELSE 0 END)          AS k_higher_for_first,
           SUM(CASE WHEN both_pass = 1 AND diff_pp > 0 THEN 1 ELSE 0 END)          AS k_higher_for_second,
           SUM(CASE WHEN both_pass = 1 AND diff_pp = 0 THEN 1 ELSE 0 END)          AS k_equal,
           MIN(CASE WHEN both_pass = 1 THEN diff_pp END)                           AS min_diff_pp,
           MAX(CASE WHEN both_pass = 1 THEN diff_pp END)                           AS max_diff_pp,
           MIN(CASE WHEN both_pass = 1 THEN rel_pct END)                           AS min_rel_pct,
           MAX(CASE WHEN both_pass = 1 THEN rel_pct END)                           AS max_rel_pct
    FROM q
    GROUP BY attr_order, attribute, basis_order, basis, pair_order, first_value, second_value
)
SELECT
    attribute,
    basis,
    first_value + ' vs ' + second_value                                      AS pair,
    n,
    6 - n                                                                    AS named_countries_failing_minimum,
    k_higher_for_first,
    k_higher_for_second,
    k_equal,
    CAST(min_diff_pp AS DECIMAL(6,1))                                        AS min_difference_pp,
    CAST(max_diff_pp AS DECIMAL(6,1))                                        AS max_difference_pp,
    CAST(min_rel_pct AS DECIMAL(7,1))                                        AS min_relative_difference_pct,
    CAST(max_rel_pct AS DECIMAL(7,1))                                        AS max_relative_difference_pct,
    CASE WHEN 6 - n >= 4 AND attr_order IN (1, 2) THEN 'MOST RULE APPLIES: not summarized; stop for the author'
         WHEN 6 - n >= 4 THEN 'not summarized (age pair; no stop)'
         ELSE 'summarized' END                                               AS status
FROM s
ORDER BY attr_order, basis_order, pair_order;
GO


/*
===============================================================================
D. 2013 AOV BY ATTRIBUTE VALUE WITHIN EACH COUNTRY AND CUSTOMER GROUP
===============================================================================
Customers active in 2013, their 2013 orders and revenue, by customer group
(7.10), country and attribute value. AOV is read for gender and marital status
only, within one named country and one group, where the cell has at least 100
orders and 100 customers. Revenue per customer is printed and not read. AOV by
age band is printed and not interpreted. 'ALL COUNTRIES' rows mix countries
and are not read.
D1: the cells. D2: gender and marital-status pairs by country (difference =
second value minus first; the absolute difference is printed per country but
is not summarized across countries). D3: 'k of n' with the range of the
relative difference, with the 'most' rule.
*/

PRINT '--- D1. 2013 AOV BY ATTRIBUTE VALUE, COUNTRY AND CUSTOMER GROUP ---';
PRINT 'ALL COUNTRIES rows: mixes countries, comparable only if amounts are in one currency, which the data cannot show (not read). revenue_per_customer_not_read: printed, not read.';

WITH o AS (
    SELECT
        f.order_number,
        MAX(f.customer_key)                                   AS customer_key,
        MIN(f.order_date)                                     AS order_dt,
        SUM(CAST(f.sales_amount AS BIGINT))                   AS revenue,
        SUM(CASE WHEN p.category = 'Bikes' THEN 1 ELSE 0 END) AS bike_lines
    FROM gold.fact_sales f
    LEFT JOIN gold.dim_products p ON p.product_key = f.product_key
    GROUP BY f.order_number
),
cu AS (
    SELECT
        customer_key,
        MIN(order_dt)                                                          AS first_dt,
        MAX(CASE WHEN order_dt IS NOT NULL AND bike_lines > 0 THEN 1 ELSE 0 END) AS is_bike,
        MAX(CASE WHEN YEAR(order_dt) = 2013 THEN 1 ELSE 0 END)                 AS act_2013,
        SUM(CASE WHEN YEAR(order_dt) = 2013 THEN 1 ELSE 0 END)                 AS orders_2013,
        SUM(CASE WHEN YEAR(order_dt) = 2013 THEN revenue ELSE 0 END)           AS revenue_2013
    FROM o
    GROUP BY customer_key
),
cc AS (
    SELECT
        cu.is_bike, cu.orders_2013, cu.revenue_2013,
        CASE WHEN c.customer_key IS NULL THEN '(no dimension row)' ELSE ISNULL(c.country, '(NULL country)') END AS country,
        CASE WHEN c.gender IS NULL THEN '(NULL)' WHEN c.gender = 'n/a' THEN 'N/A' ELSE c.gender END AS gender,
        CASE c.gender WHEN 'Female' THEN 1 WHEN 'Male' THEN 2 WHEN 'n/a' THEN 3 ELSE 4 END          AS g_ord,
        ISNULL(c.marital_status, '(NULL)')                                                          AS marital_status,
        CASE c.marital_status WHEN 'Married' THEN 1 WHEN 'Single' THEN 2 ELSE 3 END                 AS m_ord,
        bo.band_order
    FROM cu
    LEFT HASH JOIN gold.dim_customers c ON c.customer_key = cu.customer_key
    CROSS APPLY (SELECT CASE WHEN c.birthdate IS NULL OR cu.first_dt IS NULL THEN NULL
                             ELSE DATEDIFF(year, c.birthdate, cu.first_dt)
                                  - CASE WHEN DATEADD(year, DATEDIFF(year, c.birthdate, cu.first_dt), c.birthdate) > cu.first_dt THEN 1 ELSE 0 END
                        END AS age) ag
    CROSS APPLY (SELECT CASE WHEN cu.first_dt IS NULL THEN 9
                             WHEN c.birthdate IS NULL THEN 8
                             WHEN c.birthdate < '19240101' THEN 7
                             WHEN ag.age < 30 THEN 1 WHEN ag.age < 40 THEN 2 WHEN ag.age < 50 THEN 3
                             WHEN ag.age < 60 THEN 4 WHEN ag.age < 70 THEN 5 WHEN ag.age < 90 THEN 6
                             ELSE 10 END AS band_order) bo
    WHERE cu.act_2013 = 1
),
v AS (
    SELECT u.attr_order, u.attribute, u.value_order, cc.country, cc.orders_2013, cc.revenue_2013,
           CASE WHEN cc.is_bike = 1 THEN 1 ELSE 2 END                                   AS grp_order,
           CASE WHEN cc.is_bike = 1 THEN 'Bike customer' ELSE 'No bikes customer' END   AS grp,
           CASE WHEN (u.attr_order IN (1, 2) AND u.value_order <= 2) OR (u.attr_order = 3 AND u.value_order <= 6) THEN 1 ELSE 0 END AS is_real,
           CASE WHEN u.attr_order = 1 THEN cc.gender
                WHEN u.attr_order = 2 THEN cc.marital_status
                ELSE CASE cc.band_order WHEN 1 THEN 'under 30' WHEN 2 THEN '30-39' WHEN 3 THEN '40-49'
                                        WHEN 4 THEN '50-59' WHEN 5 THEN '60-69' WHEN 6 THEN '70-89'
                                        WHEN 7 THEN 'birthdate before 1924 (data-quality flag)'
                                        WHEN 8 THEN 'Unknown: no birthdate' WHEN 9 THEN 'No dated order'
                                        ELSE '90+ outside the flag (must be 0)' END END AS value
    FROM cc
    CROSS APPLY (VALUES (1, 'gender', cc.g_ord), (2, 'marital status', cc.m_ord), (3, 'age band', cc.band_order))
                AS u(attr_order, attribute, value_order)
),
g AS (
    SELECT attr_order, attribute, value_order, value, is_real, grp_order, grp,
           CASE WHEN GROUPING(country) = 1 THEN 'ALL COUNTRIES' ELSE country END AS country,
           COUNT(*)          AS customers,
           SUM(orders_2013)  AS orders,
           SUM(revenue_2013) AS revenue
    FROM v
    GROUP BY GROUPING SETS ((attr_order, attribute, value_order, value, is_real, grp_order, grp, country),
                            (attr_order, attribute, value_order, value, is_real, grp_order, grp))
)
SELECT
    attribute,
    grp                                                                      AS customer_group,
    value,
    country,
    customers,
    orders,
    revenue,
    CAST(1.0 * revenue / NULLIF(orders, 0) AS DECIMAL(12,2))                 AS aov,
    CAST(1.0 * revenue / NULLIF(customers, 0) AS DECIMAL(12,2))              AS revenue_per_customer_not_read,
    CASE WHEN country = 'ALL COUNTRIES' THEN 'mixes countries (not read)'
         WHEN country = 'N/A' THEN 'not a country (not read)'
         WHEN is_real = 0 THEN 'not interpreted (flag or missing row)'
         WHEN attr_order = 3 THEN 'age: printed, not interpreted'
         WHEN orders >= 100 AND customers >= 100 THEN 'interpreted (within this country and group)'
         ELSE 'not interpreted (<100 orders or customers)' END              AS reading
FROM g
ORDER BY attr_order, grp_order, value_order,
         CASE WHEN country = 'ALL COUNTRIES' THEN 0 WHEN country = 'N/A' THEN 2 ELSE 1 END, country;
GO

PRINT '--- D2. 2013 AOV PAIRS BY COUNTRY AND CUSTOMER GROUP, GENDER AND MARITAL STATUS (DIFFERENCE = SECOND MINUS FIRST) ---';
PRINT 'difference_aov: printed per country; not summarized across countries (amounts may be in different currencies).';

WITH o AS (
    SELECT
        f.order_number,
        MAX(f.customer_key)                                   AS customer_key,
        MIN(f.order_date)                                     AS order_dt,
        SUM(CAST(f.sales_amount AS BIGINT))                   AS revenue,
        SUM(CASE WHEN p.category = 'Bikes' THEN 1 ELSE 0 END) AS bike_lines
    FROM gold.fact_sales f
    LEFT JOIN gold.dim_products p ON p.product_key = f.product_key
    GROUP BY f.order_number
),
cu AS (
    SELECT
        customer_key,
        MAX(CASE WHEN order_dt IS NOT NULL AND bike_lines > 0 THEN 1 ELSE 0 END) AS is_bike,
        MAX(CASE WHEN YEAR(order_dt) = 2013 THEN 1 ELSE 0 END)                 AS act_2013,
        SUM(CASE WHEN YEAR(order_dt) = 2013 THEN 1 ELSE 0 END)                 AS orders_2013,
        SUM(CASE WHEN YEAR(order_dt) = 2013 THEN revenue ELSE 0 END)           AS revenue_2013
    FROM o
    GROUP BY customer_key
),
cc AS (
    SELECT
        cu.is_bike, cu.orders_2013, cu.revenue_2013,
        CASE WHEN c.customer_key IS NULL THEN '(no dimension row)' ELSE ISNULL(c.country, '(NULL country)') END AS country,
        c.gender,
        CASE c.gender WHEN 'Female' THEN 1 WHEN 'Male' THEN 2 WHEN 'n/a' THEN 3 ELSE 4 END          AS g_ord,
        c.marital_status,
        CASE c.marital_status WHEN 'Married' THEN 1 WHEN 'Single' THEN 2 ELSE 3 END                 AS m_ord
    FROM cu
    LEFT HASH JOIN gold.dim_customers c ON c.customer_key = cu.customer_key
    WHERE cu.act_2013 = 1
),
v AS (
    SELECT u.attr_order, u.attribute, u.value_order, cc.country, cc.orders_2013, cc.revenue_2013,
           CASE WHEN cc.is_bike = 1 THEN 1 ELSE 2 END                                   AS grp_order,
           CASE WHEN cc.is_bike = 1 THEN 'Bike customer' ELSE 'No bikes customer' END   AS grp,
           CASE WHEN u.attr_order = 1 THEN cc.gender ELSE cc.marital_status END         AS value
    FROM cc
    CROSS APPLY (VALUES (1, 'gender', cc.g_ord), (2, 'marital status', cc.m_ord)) AS u(attr_order, attribute, value_order)
    WHERE u.value_order <= 2
      AND cc.country IN ('United States', 'Australia', 'United Kingdom', 'France', 'Germany', 'Canada')
),
g AS (
    SELECT attr_order, attribute, value_order, value, grp_order, grp, country,
           COUNT(*) AS customers, SUM(orders_2013) AS orders,
           1.0 * SUM(revenue_2013) / NULLIF(SUM(orders_2013), 0) AS aov
    FROM v
    GROUP BY attr_order, attribute, value_order, value, grp_order, grp, country
),
p AS (
    SELECT g.*,
           LAG(value_order) OVER (PARTITION BY attr_order, grp_order, country ORDER BY value_order) AS prev_order,
           LAG(value)       OVER (PARTITION BY attr_order, grp_order, country ORDER BY value_order) AS prev_value,
           LAG(customers)   OVER (PARTITION BY attr_order, grp_order, country ORDER BY value_order) AS prev_customers,
           LAG(orders)      OVER (PARTITION BY attr_order, grp_order, country ORDER BY value_order) AS prev_orders,
           LAG(aov)         OVER (PARTITION BY attr_order, grp_order, country ORDER BY value_order) AS prev_aov
    FROM g
)
SELECT
    attribute,
    grp                                                                      AS customer_group,
    prev_value + ' vs ' + value                                              AS pair,
    country,
    prev_customers                                                           AS first_customers,
    prev_orders                                                              AS first_orders,
    customers                                                                AS second_customers,
    orders                                                                   AS second_orders,
    CAST(prev_aov AS DECIMAL(12,2))                                          AS first_aov,
    CAST(aov AS DECIMAL(12,2))                                               AS second_aov,
    CAST(aov - prev_aov AS DECIMAL(12,2))                                    AS difference_aov,
    CAST(100.0 * (aov / NULLIF(prev_aov, 0) - 1) AS DECIMAL(7,1))            AS relative_difference_pct,
    CASE WHEN prev_customers >= 100 AND customers >= 100 AND prev_orders >= 100 AND orders >= 100
         THEN 'both pass' ELSE 'not interpreted (<100 orders or customers)' END AS minimum,
    CASE WHEN aov > prev_aov THEN 'higher for ' + value
         WHEN aov < prev_aov THEN 'higher for ' + prev_value
         ELSE 'equal' END                                                    AS direction
FROM p
WHERE prev_order = value_order - 1
ORDER BY attr_order, grp_order, country;
GO

PRINT '--- D3. 2013 AOV: K OF N + RANGE OF THE RELATIVE DIFFERENCE BY PAIR AND CUSTOMER GROUP (N/A EXCLUDED) ---';

WITH o AS (
    SELECT
        f.order_number,
        MAX(f.customer_key)                                   AS customer_key,
        MIN(f.order_date)                                     AS order_dt,
        SUM(CAST(f.sales_amount AS BIGINT))                   AS revenue,
        SUM(CASE WHEN p.category = 'Bikes' THEN 1 ELSE 0 END) AS bike_lines
    FROM gold.fact_sales f
    LEFT JOIN gold.dim_products p ON p.product_key = f.product_key
    GROUP BY f.order_number
),
cu AS (
    SELECT
        customer_key,
        MAX(CASE WHEN order_dt IS NOT NULL AND bike_lines > 0 THEN 1 ELSE 0 END) AS is_bike,
        MAX(CASE WHEN YEAR(order_dt) = 2013 THEN 1 ELSE 0 END)                 AS act_2013,
        SUM(CASE WHEN YEAR(order_dt) = 2013 THEN 1 ELSE 0 END)                 AS orders_2013,
        SUM(CASE WHEN YEAR(order_dt) = 2013 THEN revenue ELSE 0 END)           AS revenue_2013
    FROM o
    GROUP BY customer_key
),
cc AS (
    SELECT
        cu.is_bike, cu.orders_2013, cu.revenue_2013,
        CASE WHEN c.customer_key IS NULL THEN '(no dimension row)' ELSE ISNULL(c.country, '(NULL country)') END AS country,
        c.gender,
        CASE c.gender WHEN 'Female' THEN 1 WHEN 'Male' THEN 2 WHEN 'n/a' THEN 3 ELSE 4 END          AS g_ord,
        c.marital_status,
        CASE c.marital_status WHEN 'Married' THEN 1 WHEN 'Single' THEN 2 ELSE 3 END                 AS m_ord
    FROM cu
    LEFT HASH JOIN gold.dim_customers c ON c.customer_key = cu.customer_key
    WHERE cu.act_2013 = 1
),
v AS (
    SELECT u.attr_order, u.attribute, u.value_order, cc.country, cc.orders_2013, cc.revenue_2013,
           CASE WHEN cc.is_bike = 1 THEN 1 ELSE 2 END                                   AS grp_order,
           CASE WHEN cc.is_bike = 1 THEN 'Bike customer' ELSE 'No bikes customer' END   AS grp,
           CASE WHEN u.attr_order = 1 THEN cc.gender ELSE cc.marital_status END         AS value
    FROM cc
    CROSS APPLY (VALUES (1, 'gender', cc.g_ord), (2, 'marital status', cc.m_ord)) AS u(attr_order, attribute, value_order)
    WHERE u.value_order <= 2
      AND cc.country IN ('United States', 'Australia', 'United Kingdom', 'France', 'Germany', 'Canada')
),
g AS (
    SELECT attr_order, attribute, value_order, value, grp_order, grp, country,
           COUNT(*) AS customers, SUM(orders_2013) AS orders,
           1.0 * SUM(revenue_2013) / NULLIF(SUM(orders_2013), 0) AS aov
    FROM v
    GROUP BY attr_order, attribute, value_order, value, grp_order, grp, country
),
p AS (
    SELECT g.*,
           LAG(value_order) OVER (PARTITION BY attr_order, grp_order, country ORDER BY value_order) AS prev_order,
           LAG(value)       OVER (PARTITION BY attr_order, grp_order, country ORDER BY value_order) AS prev_value,
           LAG(customers)   OVER (PARTITION BY attr_order, grp_order, country ORDER BY value_order) AS prev_customers,
           LAG(orders)      OVER (PARTITION BY attr_order, grp_order, country ORDER BY value_order) AS prev_orders,
           LAG(aov)         OVER (PARTITION BY attr_order, grp_order, country ORDER BY value_order) AS prev_aov
    FROM g
),
q AS (
    SELECT attr_order, attribute, grp_order, grp, prev_value AS first_value, value AS second_value,
           CASE WHEN prev_customers >= 100 AND customers >= 100 AND prev_orders >= 100 AND orders >= 100 THEN 1 ELSE 0 END AS both_pass,
           aov - prev_aov                                                       AS diff,
           100.0 * (aov / NULLIF(prev_aov, 0) - 1)                              AS rel_pct
    FROM p
    WHERE prev_order = value_order - 1
),
s AS (
    SELECT attr_order, attribute, grp_order, grp, first_value, second_value,
           SUM(both_pass)                                                       AS n,
           SUM(CASE WHEN both_pass = 1 AND diff < 0 THEN 1 ELSE 0 END)          AS k_higher_for_first,
           SUM(CASE WHEN both_pass = 1 AND diff > 0 THEN 1 ELSE 0 END)          AS k_higher_for_second,
           SUM(CASE WHEN both_pass = 1 AND diff = 0 THEN 1 ELSE 0 END)          AS k_equal,
           MIN(CASE WHEN both_pass = 1 THEN rel_pct END)                        AS min_rel_pct,
           MAX(CASE WHEN both_pass = 1 THEN rel_pct END)                        AS max_rel_pct
    FROM q
    GROUP BY attr_order, attribute, grp_order, grp, first_value, second_value
)
SELECT
    attribute,
    grp                                                                      AS customer_group,
    first_value + ' vs ' + second_value                                      AS pair,
    n,
    6 - n                                                                    AS named_countries_failing_minimum,
    k_higher_for_first,
    k_higher_for_second,
    k_equal,
    CAST(min_rel_pct AS DECIMAL(7,1))                                        AS min_relative_difference_pct,
    CAST(max_rel_pct AS DECIMAL(7,1))                                        AS max_relative_difference_pct,
    CASE WHEN 6 - n >= 4 THEN 'MOST RULE APPLIES: not summarized; stop for the author'
         ELSE 'summarized' END                                               AS status
FROM s
ORDER BY attr_order, grp_order;
GO


/*
===============================================================================
E. CONTROL TOTALS
===============================================================================
Lines, orders, revenue, units and customers must match the fact-table totals
after the join to gold.dim_customers (a different count would mean fan-out or
lost lines); customer_key is 1:1 with customer_id; every attribute partition
adds to the customer total on both bases; the flag band, Unknown and No dated
order rows have the expected sizes and do not overlap; nobody outside the flag
band is 90 or older; the customer groups are a partition; active customers by
year match Q4 section A; 2013 orders and revenue match Q1 section A in the
gender and marital-status partitions used in D.
*/

PRINT '--- E. CONTROL TOTALS ---';

WITH o AS (
    SELECT
        f.order_number,
        MAX(f.customer_key)                                   AS customer_key,
        MIN(f.order_date)                                     AS order_dt,
        COUNT(*)                                              AS lines,
        SUM(CAST(f.sales_amount AS BIGINT))                   AS revenue,
        SUM(CAST(f.quantity AS BIGINT))                       AS units,
        SUM(CASE WHEN p.category = 'Bikes' THEN 1 ELSE 0 END) AS bike_lines
    FROM gold.fact_sales f
    LEFT JOIN gold.dim_products p ON p.product_key = f.product_key
    GROUP BY f.order_number
),
cu AS (
    SELECT
        customer_key,
        MIN(order_dt)                                                          AS first_dt,
        COUNT(*)                                                               AS orders,
        SUM(CAST(lines AS BIGINT))                                             AS lines,
        SUM(units)                                                             AS units,
        SUM(revenue)                                                           AS revenue,
        MAX(CASE WHEN order_dt IS NOT NULL AND bike_lines > 0 THEN 1 ELSE 0 END) AS is_bike,
        MAX(CASE WHEN bike_lines = 0 THEN 1 ELSE 0 END)                        AS has_no_bikes_order,
        MAX(CASE WHEN YEAR(order_dt) = 2011 THEN 1 ELSE 0 END)                 AS act_2011,
        MAX(CASE WHEN YEAR(order_dt) = 2012 THEN 1 ELSE 0 END)                 AS act_2012,
        MAX(CASE WHEN YEAR(order_dt) = 2013 THEN 1 ELSE 0 END)                 AS act_2013,
        SUM(CASE WHEN YEAR(order_dt) = 2013 THEN 1 ELSE 0 END)                 AS orders_2013,
        SUM(CASE WHEN YEAR(order_dt) = 2013 THEN revenue ELSE 0 END)           AS revenue_2013
    FROM o
    GROUP BY customer_key
),
cc AS (
    SELECT
        cu.*,
        c.customer_key                                                         AS dim_key,
        c.customer_id,
        c.gender,
        c.marital_status,
        c.birthdate,
        ag.age,
        bo.band_order
    FROM cu
    LEFT HASH JOIN gold.dim_customers c ON c.customer_key = cu.customer_key
    CROSS APPLY (SELECT CASE WHEN c.birthdate IS NULL OR cu.first_dt IS NULL THEN NULL
                             ELSE DATEDIFF(year, c.birthdate, cu.first_dt)
                                  - CASE WHEN DATEADD(year, DATEDIFF(year, c.birthdate, cu.first_dt), c.birthdate) > cu.first_dt THEN 1 ELSE 0 END
                        END AS age) ag
    CROSS APPLY (SELECT CASE WHEN cu.first_dt IS NULL THEN 9
                             WHEN c.birthdate IS NULL THEN 8
                             WHEN c.birthdate < '19240101' THEN 7
                             WHEN ag.age < 30 THEN 1 WHEN ag.age < 40 THEN 2 WHEN ag.age < 50 THEN 3
                             WHEN ag.age < 60 THEN 4 WHEN ag.age < 70 THEN 5 WHEN ag.age < 90 THEN 6
                             ELSE 10 END AS band_order) bo
),
rc AS (
    SELECT
        SUM(lines)                                                                         AS tot_lines,
        SUM(orders)                                                                        AS tot_orders,
        SUM(revenue)                                                                       AS tot_revenue,
        SUM(units)                                                                         AS tot_units,
        COUNT(*)                                                                           AS tot_customers,
        COUNT(DISTINCT customer_id)                                                        AS distinct_customer_ids,
        SUM(CASE WHEN dim_key IS NULL THEN lines ELSE 0 END)                               AS lines_without_dim_row,
        SUM(CASE WHEN gender IN ('Female', 'Male', 'n/a') THEN 1 ELSE 0 END)               AS gender_partition,
        SUM(CASE WHEN gender = 'n/a' THEN 1 ELSE 0 END)                                    AS gender_na,
        SUM(CASE WHEN marital_status IN ('Married', 'Single') THEN 1 ELSE 0 END)           AS marital_partition,
        SUM(CASE WHEN band_order BETWEEN 1 AND 9 THEN 1 ELSE 0 END)                        AS age_partition,
        SUM(CASE WHEN band_order = 7 THEN 1 ELSE 0 END)                                    AS flag_band,
        SUM(CASE WHEN band_order = 8 THEN 1 ELSE 0 END)                                    AS unknown_no_birthdate,
        SUM(CASE WHEN band_order = 9 THEN 1 ELSE 0 END)                                    AS no_dated_order,
        SUM(CASE WHEN birthdate IS NULL AND first_dt IS NULL THEN 1 ELSE 0 END)            AS overlap_unknown_undated,
        SUM(CASE WHEN birthdate < '19240101' AND first_dt IS NULL THEN 1 ELSE 0 END)       AS flag_without_dated_order,
        SUM(CASE WHEN birthdate >= '19240101' AND age >= 90 THEN 1 ELSE 0 END)             AS ninety_plus_outside_flag,
        SUM(is_bike)                                                                       AS bike_customers,
        SUM(1 - is_bike)                                                                   AS no_bikes_customers,
        SUM(CASE WHEN is_bike = 1 AND has_no_bikes_order = 1 THEN 1 ELSE 0 END)            AS customers_in_both,
        SUM(act_2011)                                                                      AS active_2011,
        SUM(act_2012)                                                                      AS active_2012,
        SUM(act_2013)                                                                      AS active_2013,
        SUM(act_2013 * is_bike)                                                            AS active_2013_bike,
        SUM(act_2013 * (1 - is_bike))                                                      AS active_2013_no_bikes,
        SUM(CASE WHEN act_2013 = 1 AND gender IN ('Female', 'Male', 'n/a') THEN 1 ELSE 0 END)      AS gender_partition_2013,
        SUM(CASE WHEN act_2013 = 1 AND marital_status IN ('Married', 'Single') THEN 1 ELSE 0 END)  AS marital_partition_2013,
        SUM(CASE WHEN act_2013 = 1 AND band_order BETWEEN 1 AND 9 THEN 1 ELSE 0 END)               AS age_partition_2013,
        SUM(CASE WHEN gender IN ('Female', 'Male', 'n/a') THEN orders_2013 ELSE 0 END)             AS orders_2013_gender,
        SUM(CASE WHEN gender IN ('Female', 'Male', 'n/a') THEN revenue_2013 ELSE 0 END)            AS revenue_2013_gender,
        SUM(CASE WHEN marital_status IN ('Married', 'Single') THEN orders_2013 ELSE 0 END)         AS orders_2013_marital,
        SUM(CASE WHEN marital_status IN ('Married', 'Single') THEN revenue_2013 ELSE 0 END)        AS revenue_2013_marital,
        (SELECT COUNT(*) FROM gold.dim_customers)                                          AS dim_rows,
        (SELECT COUNT(DISTINCT customer_id) FROM gold.dim_customers)                       AS dim_customer_ids,
        (SELECT COUNT(*) FROM gold.dim_customers WHERE birthdate < '19240101')             AS dim_birthdate_before_1924,
        (SELECT COUNT(*) FROM gold.dim_customers WHERE birthdate IS NULL)                  AS dim_birthdate_null
    FROM cc
)
SELECT
    c.check_name,
    c.actual_value,
    c.expected_value,
    CASE WHEN c.actual_value = c.expected_value THEN 'OK' ELSE 'MISMATCH' END AS status
FROM rc
CROSS APPLY (VALUES
    ('lines (after the join to gold.dim_customers)',                         CAST(tot_lines AS BIGINT),             CAST(60398 AS BIGINT)),
    ('orders (after the join)',                                              CAST(tot_orders AS BIGINT),            27659),
    ('revenue (after the join)',                                             CAST(tot_revenue AS BIGINT),           29356250),
    ('units (after the join)',                                               CAST(tot_units AS BIGINT),             60423),
    ('customers (distinct customer_key in the fact table)',                  CAST(tot_customers AS BIGINT),         18484),
    ('customers (rows in gold.dim_customers)',                               CAST(dim_rows AS BIGINT),              18484),
    ('customers (distinct customer_id in gold.dim_customers)',               CAST(dim_customer_ids AS BIGINT),      18484),
    ('customer_key to customer_id 1:1 (distinct customer_id after the join)', CAST(distinct_customer_ids AS BIGINT), 18484),
    ('lines without a row in gold.dim_customers',                            CAST(lines_without_dim_row AS BIGINT), 0),
    ('gender partition Female + Male + N/A (whole data)',                    CAST(gender_partition AS BIGINT),      18484),
    ('gender N/A (7.12; Q0 profile)',                                        CAST(gender_na AS BIGINT),             15),
    ('marital-status partition Married + Single (whole data)',               CAST(marital_partition AS BIGINT),     18484),
    ('age-band partition, nine rows (whole data)',                           CAST(age_partition AS BIGINT),         18484),
    ('flag band (birthdate before 1924)',                                    CAST(flag_band AS BIGINT),             15),
    ('birthdates before 1924 in gold.dim_customers (7.3)',                   CAST(dim_birthdate_before_1924 AS BIGINT), 15),
    ('Unknown: no birthdate',                                                CAST(unknown_no_birthdate AS BIGINT),  16),
    ('NULL birthdates in gold.dim_customers (7.3)',                          CAST(dim_birthdate_null AS BIGINT),    16),
    ('No dated order',                                                       CAST(no_dated_order AS BIGINT),        2),
    ('overlap: no birthdate and no dated order',                             CAST(overlap_unknown_undated AS BIGINT), 0),
    ('overlap: birthdate before 1924 and no dated order',                    CAST(flag_without_dated_order AS BIGINT), 0),
    ('customers 90 or older by exact age outside the flag band',             CAST(ninety_plus_outside_flag AS BIGINT), 0),
    ('Bike customers, whole data (Q3 section F2)',                           CAST(bike_customers AS BIGINT),        9132),
    ('No bikes customers, whole data (Q3 section F2)',                       CAST(no_bikes_customers AS BIGINT),    9352),
    ('customers in both groups',                                             CAST(customers_in_both AS BIGINT),     0),
    ('active customers 2011 (Q4 section A)',                                 CAST(active_2011 AS BIGINT),           2216),
    ('active customers 2012 (Q4 section A)',                                 CAST(active_2012 AS BIGINT),           3255),
    ('active customers 2013 (Q4 section A)',                                 CAST(active_2013 AS BIGINT),           17427),
    ('Bike customers active in 2013 (Q4 section C1)',                        CAST(active_2013_bike AS BIGINT),      8583),
    ('No bikes customers active in 2013 (Q4 section C1)',                    CAST(active_2013_no_bikes AS BIGINT),  8844),
    ('gender partition, active in 2013',                                     CAST(gender_partition_2013 AS BIGINT), 17427),
    ('marital-status partition, active in 2013',                             CAST(marital_partition_2013 AS BIGINT), 17427),
    ('age-band partition, active in 2013',                                   CAST(age_partition_2013 AS BIGINT),    17427),
    ('2013 orders in the gender partition (Q1 section A)',                   CAST(orders_2013_gender AS BIGINT),    21287),
    ('2013 revenue in the gender partition (Q1 section A)',                  CAST(revenue_2013_gender AS BIGINT),   16349836),
    ('2013 orders in the marital-status partition (Q1 section A)',           CAST(orders_2013_marital AS BIGINT),   21287),
    ('2013 revenue in the marital-status partition (Q1 section A)',          CAST(revenue_2013_marital AS BIGINT),  16349836)
) AS c(check_name, actual_value, expected_value);
GO
