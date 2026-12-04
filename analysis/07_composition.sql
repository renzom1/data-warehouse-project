/*
===============================================================================
ANALYSIS 07 - COMPOSITION BY CATEGORY, SUBCATEGORY, PRODUCT AND MODEL (Q7)
===============================================================================
Business question:
    Which categories, subcategories, products and product models account for
    the largest shares of units sold and of revenue in each year, and how do
    the largest products regroup when products sharing the prefix and code of
    product_number are counted as one model (decision 7.13)? The analysis is
    descriptive. A share of units or revenue is not popularity, profitability
    or demand, and no causal claim is made.

Data required:
    gold.fact_sales: order_number, product_key, order_date, sales_amount,
                     quantity.
    gold.dim_products: product_key -> product_number, product_name, category,
                       subcategory (295 current versions; small, so the join
                       is cheap). It is joined only after the lines have been
                       aggregated to one row per product and month.

Grain:
    - Base grain: one row of gold.fact_sales (an order line).
    - Lines get the order-level date by window (CTE l), are grouped to one row
      per product and month (CTE pm, about 2 thousand rows), and only then are
      joined to gold.dim_products (CTE pd), which adds the model and the name
      stem. Every section repeats this chain and references it once.
    - Sections: A the model rule (A1 models with their products and checks,
      plus counts by category; A2 exceptions); B subcategory x year, units and
      revenue shares; C the 10 largest products and models per year (C1 by
      revenue, C2 by units); D control totals.
    - Category shares are not printed: they are in Q2 section C and are cited
      from there (plan, section 2). D checks the category totals against it.

Definitions (decisions 7.1, 7.2, 7.8 and 7.13 in docs/decisions.md; plan in
analysis/07_plan.md):
    - Year = year of the order-level date, MIN(order_date) over the order
      (7.2). Years 2011-2013 are compared (7.1); the 2010 tail, January 2014
      and the undated orders enter only the control totals.
    - Units = SUM(quantity); revenue = SUM(sales_amount) (currency unknown,
      summed across countries, 7.11); lines = fact rows.
    - Share = the item's units (or revenue) / all units (or revenue) of the
      year, read within a year only.
    - Model (7.13) = the first two segments of product_number (prefix and
      code); a third segment is dropped. Computed as the text before the
      second '-' (the prefix is two letters, checked in A2).
    - Name stem (7.13) = the product name before its last '- '; a name with
      no '- ' is its own stem.
    - Rule checks (7.13): a model has one name stem, one category and one
      subcategory; no name stem occurs in more than one model; every
      product_number has the form PP-CCCC or PP-CCCC-SS.
    - Months with sales = distinct months of the year (order-level date) with
      at least one line of the product, or of any product of the model; first
      and last such month are printed.
    - Products in item = products with sales in that year (1 at product
      grain).
    - Ranks: within a year and grain, by the measure descending, ties broken
      by product_number (or model). tie_flag marks items that share their
      value with another item of the same year and grain. Ties at the cut
      boundary: on the rank-10 row, items_equal_to_10th = items of the year
      and grain with the same value as the 10th, and of those,
      tied_outside_top10 = how many rank below 10.
    - k / N = 10 / items of the year at that grain (the equal-distribution
      reference for a top-10 list). When N <= 10 the list holds every item,
      its share is 100% by construction and it is printed but not read.
    - Revenue per unit shows how the revenue and units rankings relate
      (revenue = units x revenue per unit). It is not read as a price: it
      mixes sizes, months, countries (7.11) and price changes within the year.

Method:
    One chain per section: lines -> product x month -> join the product
    dimension once -> (unpivot to product and model grain with CROSS APPLY
    VALUES) -> GROUP BY -> window functions for shares, ranks and ties. Every
    CTE built on the Gold views is referenced once (CLAUDE.md, Known
    pitfalls). No temp tables or other objects. Each section is its own batch.

Caveats:
    - Within a year only: the catalog changes (Accessories and Clothing appear
      in December 2012, Q2) and the number of products changes, so shares are
      not compared across years.
    - Ranks are not adjusted for time on sale (months with sales are printed).
    - Current product versions only (295 of 397 Silver rows); category and
      name are the current ones (Q2). A relaunch under a new number is a new
      product, and a new model if its code changed.
    - The model rule follows the source's coding: helmet colours are merged
      (HL-U509, -B, -R) and bike colours are not (BK-M68B, BK-M68S), so
      model-grain ranks depend on how many variants the source codes under
      one code. A coarser bike grain that merges colours is possible and is
      not computed here.
    - A share is price x volume; cost is not analysed.
    - The data may reflect how it was produced (abrupt appearances of
      products in December 2012, Q2).

Control totals (section D): lines 60,398 / orders 27,659 / revenue
    29,356,250 / units 60,423; fact lines without a product 0; products with
    sales 130 and models 47; revenue and units by year at product, model and
    subcategory grain against Q1 section A; revenue and units by category and
    year at model and subcategory grain against Q2 section C; active products
    per year against Q4 E1; product-grain top 10 by revenue against Q4 E2/E3;
    rule-check exceptions 0.

Read-only: SELECT statements only.
Run:
    scripts\run_analysis.ps1 -Script analysis\07_composition.sql -DatabaseName DataWarehouse_Test
    (or: sqlcmd -S <server> -E -C -b -W -s "|" -v DatabaseName="DataWarehouse_Test" -i analysis\07_composition.sql)
===============================================================================
*/

USE [$(DatabaseName)];
GO

SET NOCOUNT ON;
GO


/*
===============================================================================
A1. THE MODEL RULE APPLIED TO THE PRODUCTS WITH SALES
===============================================================================
One row per model (decision 7.13), over every product with at least one line
in the whole data: its category, subcategory, number of products, the
product numbers, the name stem(s) and the rule check. A model passes when it
has one name stem, one category and one subcategory.
*/
PRINT '--- A1. MODELS: PRODUCTS, NAME STEM AND RULE CHECK ---';

WITH l AS (
    SELECT
        f.product_key,
        MIN(f.order_date) OVER (PARTITION BY f.order_number) AS order_dt,
        CAST(f.sales_amount AS BIGINT)                       AS revenue,
        CAST(f.quantity AS BIGINT)                           AS units
    FROM gold.fact_sales f
),
pm AS (
    SELECT
        product_key,
        YEAR(order_dt)                                         AS yr,
        DATEFROMPARTS(YEAR(order_dt), MONTH(order_dt), 1)      AS mo,
        COUNT(*)                                               AS lines,
        SUM(units)                                             AS units,
        SUM(revenue)                                           AS revenue
    FROM l
    GROUP BY product_key, YEAR(order_dt), DATEFROMPARTS(YEAR(order_dt), MONTH(order_dt), 1)
),
pd AS (
    SELECT
        pm.yr, pm.mo, pm.lines, pm.units, pm.revenue,
        p.product_number                                       AS pn,
        p.category,
        p.subcategory,
        CASE WHEN CHARINDEX('-', p.product_number, 4) > 0
             THEN LEFT(p.product_number, CHARINDEX('-', p.product_number, 4) - 1)
             ELSE p.product_number END                         AS model,
        CASE WHEN CHARINDEX('- ', RTRIM(p.product_name)) > 0
             THEN RTRIM(LEFT(RTRIM(p.product_name),
                             LEN(RTRIM(p.product_name)) - CHARINDEX(' -', REVERSE(RTRIM(p.product_name))) - 1))
             ELSE RTRIM(p.product_name) END                    AS stem
    FROM pm
    LEFT JOIN gold.dim_products p ON p.product_key = pm.product_key
),
prod AS (
    /* One row per product with sales (whole data). */
    SELECT pn, model, stem, category, subcategory, SUM(units) AS units, SUM(revenue) AS revenue
    FROM pd
    GROUP BY pn, model, stem, category, subcategory
)
SELECT
    category,
    subcategory,
    model,
    COUNT(*)                                                       AS products,
    STRING_AGG(pn, ', ') WITHIN GROUP (ORDER BY pn)                AS product_numbers,
    MIN(stem)                                                      AS name_stem,
    COUNT(DISTINCT stem)                                           AS distinct_stems,
    COUNT(DISTINCT category)                                       AS distinct_categories,
    COUNT(DISTINCT subcategory)                                    AS distinct_subcategories,
    CASE WHEN COUNT(DISTINCT stem) = 1 AND COUNT(DISTINCT category) = 1
              AND COUNT(DISTINCT subcategory) = 1
         THEN 'passes' ELSE 'FAILS' END                            AS rule_check
FROM prod
GROUP BY category, subcategory, model
ORDER BY category, subcategory, model;
GO


PRINT '--- A1. COUNTS BY CATEGORY: PRODUCTS AND MODELS ---';

WITH l AS (
    SELECT
        f.product_key,
        CAST(f.quantity AS BIGINT) AS units
    FROM gold.fact_sales f
),
pk AS (
    SELECT product_key, COUNT(*) AS lines
    FROM l
    GROUP BY product_key
),
prod AS (
    SELECT
        p.product_number                                       AS pn,
        p.category,
        CASE WHEN CHARINDEX('-', p.product_number, 4) > 0
             THEN LEFT(p.product_number, CHARINDEX('-', p.product_number, 4) - 1)
             ELSE p.product_number END                         AS model
    FROM pk
    LEFT JOIN gold.dim_products p ON p.product_key = pk.product_key
),
mdl AS (
    SELECT category, model, COUNT(*) AS products
    FROM prod
    GROUP BY category, model
)
SELECT
    CASE WHEN GROUPING(category) = 1 THEN 'TOTAL' ELSE category END   AS category,
    SUM(products)                                                    AS products,
    COUNT(*)                                                         AS models,
    SUM(CASE WHEN products > 1 THEN 1 ELSE 0 END)                    AS models_with_more_than_one_product,
    SUM(CASE WHEN products = 1 THEN 1 ELSE 0 END)                    AS models_with_one_product,
    MIN(CASE WHEN products > 1 THEN products END)                    AS min_products_multi_model,
    MAX(products)                                                    AS max_products_per_model
FROM mdl
GROUP BY GROUPING SETS ((category), ())
ORDER BY GROUPING(category), category;
GO


/*
===============================================================================
A2. EXCEPTIONS TO THE MODEL RULE
===============================================================================
Four lists, always printed (0 when empty):
  1. models that fail a rule check (more than one name stem, category or
     subcategory): counts as a failure;
  2. name stems that occur in more than one model (a possible false split):
     counts as a failure;
  3. product numbers not of the form PP-CCCC or PP-CCCC-SS: counts as a
     failure;
  4. products with a third segment whose model has one product (expected:
     HY-1023-70): listed, not a failure.
*/
PRINT '--- A2. EXCEPTIONS TO THE MODEL RULE ---';

WITH l AS (
    SELECT f.product_key
    FROM gold.fact_sales f
),
pk AS (
    SELECT product_key, COUNT(*) AS lines
    FROM l
    GROUP BY product_key
),
prod AS (
    SELECT
        p.product_number                                       AS pn,
        p.category,
        p.subcategory,
        CASE WHEN CHARINDEX('-', p.product_number, 4) > 0
             THEN LEFT(p.product_number, CHARINDEX('-', p.product_number, 4) - 1)
             ELSE p.product_number END                         AS model,
        CASE WHEN CHARINDEX('- ', RTRIM(p.product_name)) > 0
             THEN RTRIM(LEFT(RTRIM(p.product_name),
                             LEN(RTRIM(p.product_name)) - CHARINDEX(' -', REVERSE(RTRIM(p.product_name))) - 1))
             ELSE RTRIM(p.product_name) END                    AS stem,
        CASE WHEN CHARINDEX('-', p.product_number, 4) > 0 THEN 1 ELSE 0 END AS has_third_segment,
        CASE WHEN p.product_number LIKE '[A-Z][A-Z]-[A-Z0-9][A-Z0-9][A-Z0-9][A-Z0-9]'
               OR p.product_number LIKE '[A-Z][A-Z]-[A-Z0-9][A-Z0-9][A-Z0-9][A-Z0-9]-[A-Z0-9]'
               OR p.product_number LIKE '[A-Z][A-Z]-[A-Z0-9][A-Z0-9][A-Z0-9][A-Z0-9]-[A-Z0-9][A-Z0-9]'
             THEN 1 ELSE 0 END                                 AS form_ok
    FROM pk
    LEFT JOIN gold.dim_products p ON p.product_key = pk.product_key
),
w1 AS (
    SELECT
        prod.*,
        COUNT(*)     OVER (PARTITION BY model)                        AS products_in_model,
        DENSE_RANK() OVER (PARTITION BY model ORDER BY stem)          AS dr_stem,
        DENSE_RANK() OVER (PARTITION BY model ORDER BY category)      AS dr_category,
        DENSE_RANK() OVER (PARTITION BY model ORDER BY subcategory)   AS dr_subcategory,
        DENSE_RANK() OVER (PARTITION BY stem ORDER BY model)          AS dr_model_of_stem
    FROM prod
),
w2 AS (
    SELECT
        w1.*,
        MAX(dr_stem)          OVER (PARTITION BY model) AS stems_in_model,
        MAX(dr_category)      OVER (PARTITION BY model) AS categories_in_model,
        MAX(dr_subcategory)   OVER (PARTITION BY model) AS subcategories_in_model,
        MAX(dr_model_of_stem) OVER (PARTITION BY stem)  AS models_of_stem
    FROM w1
),
flags AS (
    SELECT x.exception_no, w2.pn, w2.model
    FROM w2
    CROSS APPLY (VALUES
        (1, CASE WHEN stems_in_model > 1 OR categories_in_model > 1 OR subcategories_in_model > 1 THEN 1 ELSE 0 END),
        (2, CASE WHEN models_of_stem > 1 THEN 1 ELSE 0 END),
        (3, CASE WHEN form_ok = 0 THEN 1 ELSE 0 END),
        (4, CASE WHEN has_third_segment = 1 AND products_in_model = 1 THEN 1 ELSE 0 END)
    ) x(exception_no, hit)
    WHERE x.hit = 1
)
SELECT
    t.exception_no,
    t.exception,
    t.counts_as_failure,
    COUNT(f.pn)                                                    AS products,
    COUNT(DISTINCT f.model)                                        AS models,
    ISNULL(STRING_AGG(f.pn, ', ') WITHIN GROUP (ORDER BY f.pn), '') AS product_numbers
FROM (VALUES
    (1, 'model fails a rule check (more than one name stem, category or subcategory)', 'yes'),
    (2, 'name stem occurs in more than one model',                                    'yes'),
    (3, 'product number not of the form PP-CCCC or PP-CCCC-SS',                       'yes'),
    (4, 'third segment, but the only product of its model',                           'no (listed)')
) t(exception_no, exception, counts_as_failure)
LEFT JOIN flags f ON f.exception_no = t.exception_no
GROUP BY t.exception_no, t.exception, t.counts_as_failure
ORDER BY t.exception_no;
GO


/*
===============================================================================
B. SUBCATEGORY x YEAR: UNITS AND REVENUE SHARES (2011-2013)
===============================================================================
One row per subcategory with sales in the year: lines, units, revenue, the
share of the year's units and of the year's revenue, and the products sold.
N = subcategories with sales in the year. Category shares are in Q2 section C
and are not repeated here.
*/
PRINT '--- B. SUBCATEGORY x YEAR: UNITS AND REVENUE SHARES ---';

WITH l AS (
    SELECT
        f.product_key,
        MIN(f.order_date) OVER (PARTITION BY f.order_number) AS order_dt,
        CAST(f.sales_amount AS BIGINT)                       AS revenue,
        CAST(f.quantity AS BIGINT)                           AS units
    FROM gold.fact_sales f
),
py AS (
    SELECT product_key, YEAR(order_dt) AS yr, COUNT(*) AS lines, SUM(units) AS units, SUM(revenue) AS revenue
    FROM l
    WHERE YEAR(order_dt) BETWEEN 2011 AND 2013
    GROUP BY product_key, YEAR(order_dt)
),
sy AS (
    SELECT
        py.yr, p.category, p.subcategory,
        SUM(py.lines)                    AS lines,
        SUM(py.units)                    AS units,
        SUM(py.revenue)                  AS revenue,
        COUNT(DISTINCT p.product_number) AS products_sold
    FROM py
    LEFT JOIN gold.dim_products p ON p.product_key = py.product_key
    GROUP BY py.yr, p.category, p.subcategory
)
SELECT
    yr                                                                       AS year,
    category,
    subcategory,
    lines,
    units,
    revenue,
    CAST(units   * 100.0 / SUM(units)   OVER (PARTITION BY yr) AS DECIMAL(6,2)) AS share_units_pct,
    CAST(revenue * 100.0 / SUM(revenue) OVER (PARTITION BY yr) AS DECIMAL(6,2)) AS share_revenue_pct,
    products_sold,
    COUNT(*) OVER (PARTITION BY yr)                                          AS subcategories_in_year
FROM sy
ORDER BY yr, category, subcategory;
GO


/*
===============================================================================
C1. THE 10 LARGEST PRODUCTS AND MODELS PER YEAR, BY REVENUE
===============================================================================
Per year (2011-2013) and grain (product, model): the 10 items with the most
revenue, with revenue, units, their shares of the year, revenue per unit,
products in the item, months with sales (count, first, last), rank and tie
flag; N and k / N at each grain; ties at the cut boundary on the rank-10 row.
Ranks are not adjusted for time on sale. Model-grain ranks depend on how many
variants the source codes under one code (7.13).
*/
PRINT '--- C1. THE 10 LARGEST PRODUCTS AND MODELS PER YEAR, BY REVENUE ---';

WITH l AS (
    SELECT
        f.product_key,
        MIN(f.order_date) OVER (PARTITION BY f.order_number) AS order_dt,
        CAST(f.sales_amount AS BIGINT)                       AS revenue,
        CAST(f.quantity AS BIGINT)                           AS units
    FROM gold.fact_sales f
),
pm AS (
    SELECT
        product_key,
        YEAR(order_dt)                                         AS yr,
        DATEFROMPARTS(YEAR(order_dt), MONTH(order_dt), 1)      AS mo,
        SUM(units)                                             AS units,
        SUM(revenue)                                           AS revenue
    FROM l
    WHERE YEAR(order_dt) BETWEEN 2011 AND 2013
    GROUP BY product_key, YEAR(order_dt), DATEFROMPARTS(YEAR(order_dt), MONTH(order_dt), 1)
),
pd AS (
    SELECT
        pm.yr, pm.mo, pm.units, pm.revenue,
        p.product_number                                       AS pn,
        p.category,
        p.subcategory,
        CASE WHEN CHARINDEX('-', p.product_number, 4) > 0
             THEN LEFT(p.product_number, CHARINDEX('-', p.product_number, 4) - 1)
             ELSE p.product_number END                         AS model
    FROM pm
    LEFT JOIN gold.dim_products p ON p.product_key = pm.product_key
),
it AS (
    SELECT
        pd.yr, v.grain, v.item,
        MAX(pd.category)       AS category,
        MAX(pd.subcategory)    AS subcategory,
        COUNT(DISTINCT pd.pn)  AS products_in_item,
        SUM(pd.revenue)        AS revenue,
        SUM(pd.units)          AS units,
        COUNT(DISTINCT pd.mo)  AS months_with_sales,
        MIN(pd.mo)             AS first_month,
        MAX(pd.mo)             AS last_month
    FROM pd
    CROSS APPLY (VALUES ('product', pd.pn), ('model', pd.model)) v(grain, item)
    GROUP BY pd.yr, v.grain, v.item
),
r AS (
    SELECT
        it.*,
        ROW_NUMBER() OVER (PARTITION BY yr, grain ORDER BY revenue DESC, item) AS rk,
        COUNT(*)     OVER (PARTITION BY yr, grain)                             AS n_items,
        SUM(revenue) OVER (PARTITION BY yr, grain)                             AS year_revenue,
        SUM(units)   OVER (PARTITION BY yr, grain)                             AS year_units,
        COUNT(*)     OVER (PARTITION BY yr, grain, revenue)                    AS same_value
    FROM it
),
r2 AS (
    SELECT r.*, MAX(CASE WHEN rk = 10 THEN revenue END) OVER (PARTITION BY yr, grain) AS value_10th
    FROM r
),
r3 AS (
    SELECT
        r2.*,
        SUM(CASE WHEN revenue = value_10th THEN 1 ELSE 0 END)              OVER (PARTITION BY yr, grain) AS equal_to_10th,
        SUM(CASE WHEN revenue = value_10th AND rk > 10 THEN 1 ELSE 0 END)  OVER (PARTITION BY yr, grain) AS tied_outside
    FROM r2
)
SELECT
    yr                                                                  AS year,
    grain,
    rk                                                                  AS rank_in_year,
    item,
    category,
    subcategory,
    products_in_item,
    revenue,
    units,
    CAST(revenue * 100.0 / year_revenue AS DECIMAL(6,2))                AS pct_of_year_revenue,
    CAST(units   * 100.0 / year_units   AS DECIMAL(6,2))                AS pct_of_year_units,
    CAST(revenue * 1.0 / NULLIF(units, 0) AS DECIMAL(12,2))             AS revenue_per_unit,
    months_with_sales,
    CONVERT(CHAR(7), first_month, 120)                                  AS first_month,
    CONVERT(CHAR(7), last_month, 120)                                   AS last_month,
    CASE WHEN same_value > 1 THEN 'tied in revenue' ELSE '' END         AS tie_flag,
    n_items                                                             AS items_in_year,
    CAST(CASE WHEN n_items <= 10 THEN 100.0 ELSE 1000.0 / n_items END AS DECIMAL(6,1)) AS k_over_n_pct,
    CASE WHEN rk = 10 THEN CAST(equal_to_10th AS VARCHAR(10)) ELSE '' END AS items_equal_to_10th,
    CASE WHEN rk = 10 THEN CAST(tied_outside AS VARCHAR(10)) ELSE '' END  AS tied_outside_top10,
    CASE WHEN n_items <= 10 THEN 'list holds every item: not read' ELSE '' END AS list_note
FROM r3
WHERE rk <= 10
ORDER BY yr, CASE grain WHEN 'product' THEN 1 ELSE 2 END, rk;
GO


/*
===============================================================================
C2. THE 10 LARGEST PRODUCTS AND MODELS PER YEAR, BY UNITS
===============================================================================
Same as C1, ranked by units (currency-free). Ties in units are more likely
than in revenue (small integers); the boundary columns show them.
*/
PRINT '--- C2. THE 10 LARGEST PRODUCTS AND MODELS PER YEAR, BY UNITS ---';

WITH l AS (
    SELECT
        f.product_key,
        MIN(f.order_date) OVER (PARTITION BY f.order_number) AS order_dt,
        CAST(f.sales_amount AS BIGINT)                       AS revenue,
        CAST(f.quantity AS BIGINT)                           AS units
    FROM gold.fact_sales f
),
pm AS (
    SELECT
        product_key,
        YEAR(order_dt)                                         AS yr,
        DATEFROMPARTS(YEAR(order_dt), MONTH(order_dt), 1)      AS mo,
        SUM(units)                                             AS units,
        SUM(revenue)                                           AS revenue
    FROM l
    WHERE YEAR(order_dt) BETWEEN 2011 AND 2013
    GROUP BY product_key, YEAR(order_dt), DATEFROMPARTS(YEAR(order_dt), MONTH(order_dt), 1)
),
pd AS (
    SELECT
        pm.yr, pm.mo, pm.units, pm.revenue,
        p.product_number                                       AS pn,
        p.category,
        p.subcategory,
        CASE WHEN CHARINDEX('-', p.product_number, 4) > 0
             THEN LEFT(p.product_number, CHARINDEX('-', p.product_number, 4) - 1)
             ELSE p.product_number END                         AS model
    FROM pm
    LEFT JOIN gold.dim_products p ON p.product_key = pm.product_key
),
it AS (
    SELECT
        pd.yr, v.grain, v.item,
        MAX(pd.category)       AS category,
        MAX(pd.subcategory)    AS subcategory,
        COUNT(DISTINCT pd.pn)  AS products_in_item,
        SUM(pd.revenue)        AS revenue,
        SUM(pd.units)          AS units,
        COUNT(DISTINCT pd.mo)  AS months_with_sales,
        MIN(pd.mo)             AS first_month,
        MAX(pd.mo)             AS last_month
    FROM pd
    CROSS APPLY (VALUES ('product', pd.pn), ('model', pd.model)) v(grain, item)
    GROUP BY pd.yr, v.grain, v.item
),
r AS (
    SELECT
        it.*,
        ROW_NUMBER() OVER (PARTITION BY yr, grain ORDER BY units DESC, item) AS rk,
        COUNT(*)     OVER (PARTITION BY yr, grain)                           AS n_items,
        SUM(revenue) OVER (PARTITION BY yr, grain)                           AS year_revenue,
        SUM(units)   OVER (PARTITION BY yr, grain)                           AS year_units,
        COUNT(*)     OVER (PARTITION BY yr, grain, units)                    AS same_value
    FROM it
),
r2 AS (
    SELECT r.*, MAX(CASE WHEN rk = 10 THEN units END) OVER (PARTITION BY yr, grain) AS value_10th
    FROM r
),
r3 AS (
    SELECT
        r2.*,
        SUM(CASE WHEN units = value_10th THEN 1 ELSE 0 END)              OVER (PARTITION BY yr, grain) AS equal_to_10th,
        SUM(CASE WHEN units = value_10th AND rk > 10 THEN 1 ELSE 0 END)  OVER (PARTITION BY yr, grain) AS tied_outside
    FROM r2
)
SELECT
    yr                                                                  AS year,
    grain,
    rk                                                                  AS rank_in_year,
    item,
    category,
    subcategory,
    products_in_item,
    units,
    revenue,
    CAST(units   * 100.0 / year_units   AS DECIMAL(6,2))                AS pct_of_year_units,
    CAST(revenue * 100.0 / year_revenue AS DECIMAL(6,2))                AS pct_of_year_revenue,
    CAST(revenue * 1.0 / NULLIF(units, 0) AS DECIMAL(12,2))             AS revenue_per_unit,
    months_with_sales,
    CONVERT(CHAR(7), first_month, 120)                                  AS first_month,
    CONVERT(CHAR(7), last_month, 120)                                   AS last_month,
    CASE WHEN same_value > 1 THEN 'tied in units' ELSE '' END           AS tie_flag,
    n_items                                                             AS items_in_year,
    CAST(CASE WHEN n_items <= 10 THEN 100.0 ELSE 1000.0 / n_items END AS DECIMAL(6,1)) AS k_over_n_pct,
    CASE WHEN rk = 10 THEN CAST(equal_to_10th AS VARCHAR(10)) ELSE '' END AS items_equal_to_10th,
    CASE WHEN rk = 10 THEN CAST(tied_outside AS VARCHAR(10)) ELSE '' END  AS tied_outside_top10,
    CASE WHEN n_items <= 10 THEN 'list holds every item: not read' ELSE '' END AS list_note
FROM r3
WHERE rk <= 10
ORDER BY yr, CASE grain WHEN 'product' THEN 1 ELSE 2 END, rk;
GO


/*
===============================================================================
D. CONTROL TOTALS
===============================================================================
Four check tables, each from one chain:
  D1 dataset totals (lines, orders, revenue, units, lines without a product);
  D2 revenue and units by year at product, model and subcategory grain
     (Q1 section A), and by category and year at model and subcategory grain
     (Q2 section C);
  D3 products and models, active products per year (Q4 E1) and the rule
     checks of 7.13;
  D4 the product-grain top 10 by revenue per year against Q4 E2 and E3.
*/
PRINT '--- D. CONTROL TOTALS ---';

WITH t AS (
    SELECT
        COUNT(*)                                                    AS lines,
        COUNT(DISTINCT f.order_number)                              AS orders,
        SUM(CAST(f.sales_amount AS BIGINT))                         AS revenue,
        SUM(CAST(f.quantity AS BIGINT))                             AS units,
        SUM(CASE WHEN p.product_number IS NULL THEN 1 ELSE 0 END)   AS lines_without_product
    FROM gold.fact_sales f
    LEFT JOIN gold.dim_products p ON p.product_key = f.product_key
)
SELECT
    c.check_name,
    c.actual_value,
    c.expected_value,
    CASE WHEN c.actual_value = c.expected_value THEN 'OK' ELSE 'MISMATCH' END AS status
FROM t
CROSS APPLY (VALUES
    ('D1 lines',                         CAST(lines AS BIGINT),                 CAST(60398 AS BIGINT)),
    ('D1 orders',                        CAST(orders AS BIGINT),                27659),
    ('D1 revenue',                       CAST(revenue AS BIGINT),               29356250),
    ('D1 units',                         CAST(units AS BIGINT),                 60423),
    ('D1 fact lines without a product',  CAST(lines_without_product AS BIGINT), 0)
) c(check_name, actual_value, expected_value);
GO

WITH l AS (
    SELECT
        f.product_key,
        MIN(f.order_date) OVER (PARTITION BY f.order_number) AS order_dt,
        CAST(f.sales_amount AS BIGINT)                       AS revenue,
        CAST(f.quantity AS BIGINT)                           AS units
    FROM gold.fact_sales f
),
py AS (
    SELECT product_key, YEAR(order_dt) AS yr, SUM(units) AS units, SUM(revenue) AS revenue
    FROM l
    WHERE YEAR(order_dt) BETWEEN 2011 AND 2013
    GROUP BY product_key, YEAR(order_dt)
),
pd AS (
    SELECT
        py.yr, py.units, py.revenue,
        p.product_number                                       AS pn,
        p.category,
        p.category + ' | ' + p.subcategory                     AS subcat,
        CASE WHEN CHARINDEX('-', p.product_number, 4) > 0
             THEN LEFT(p.product_number, CHARINDEX('-', p.product_number, 4) - 1)
             ELSE p.product_number END                         AS model
    FROM py
    LEFT JOIN gold.dim_products p ON p.product_key = py.product_key
),
it AS (
    /* One row per item and year at each grain; the item's category is taken
       at the item level, so the category checks test the grain itself.
       Items with no key (NULL) are dropped here and would show as a
       mismatch in the year totals. */
    SELECT pd.yr, v.grain, v.item, MAX(pd.category) AS category,
           SUM(pd.units) AS units, SUM(pd.revenue) AS revenue
    FROM pd
    CROSS APPLY (VALUES ('product', pd.pn), ('model', pd.model), ('subcategory', pd.subcat)) v(grain, item)
    WHERE v.item IS NOT NULL
    GROUP BY pd.yr, v.grain, v.item
),
agg AS (
    SELECT
        grain, yr,
        CASE WHEN GROUPING(category) = 1 THEN 'all categories' ELSE category END AS category,
        SUM(units)   AS units,
        SUM(revenue) AS revenue
    FROM it
    GROUP BY GROUPING SETS ((grain, yr), (grain, yr, category))
),
act AS (
    SELECT a.grain, a.yr, a.category, m.measure, m.val
    FROM agg a
    CROSS APPLY (VALUES ('revenue', a.revenue), ('units', a.units)) m(measure, val)
),
exp_year AS (
    SELECT g.grain, y.yr, 'all categories' AS category, m.measure, m.val
    FROM (VALUES ('product'), ('model'), ('subcategory')) g(grain)
    CROSS JOIN (VALUES (2011, CAST(7075088 AS BIGINT), CAST(2216 AS BIGINT)),
                       (2012, 5842231, 3397),
                       (2013, 16349836, 52823)) y(yr, revenue, units)
    CROSS APPLY (VALUES ('revenue', y.revenue), ('units', y.units)) m(measure, val)
),
exp_cat AS (
    SELECT g.grain, c.yr, c.category, m.measure, m.val
    FROM (VALUES ('model'), ('subcategory')) g(grain)
    CROSS JOIN (VALUES ('Accessories', 2011, CAST(0 AS BIGINT), CAST(0 AS BIGINT)),
                       ('Accessories', 2012, 2146,     106),
                       ('Accessories', 2013, 667750,   34426),
                       ('Bikes',       2011, 7075088,  2216),
                       ('Bikes',       2012, 5839443,  3269),
                       ('Bikes',       2013, 15358322, 9706),
                       ('Clothing',    2011, 0,        0),
                       ('Clothing',    2012, 642,      22),
                       ('Clothing',    2013, 323764,   8691)) c(category, yr, revenue, units)
    CROSS APPLY (VALUES ('revenue', c.revenue), ('units', c.units)) m(measure, val)
),
e AS (
    SELECT * FROM exp_year
    UNION ALL
    SELECT * FROM exp_cat
)
SELECT
    'D2 ' + e.measure + ', ' + CAST(e.yr AS VARCHAR(4)) + ', ' + e.grain + ' grain, ' + e.category
        + CASE WHEN e.category = 'all categories' THEN ' (Q1 A)' ELSE ' (Q2 C)' END AS check_name,
    ISNULL(a.val, 0)                                                              AS actual_value,
    e.val                                                                         AS expected_value,
    CASE WHEN ISNULL(a.val, 0) = e.val THEN 'OK' ELSE 'MISMATCH' END              AS status
FROM e
LEFT JOIN act a
       ON a.grain = e.grain AND a.yr = e.yr AND a.category = e.category AND a.measure = e.measure
ORDER BY CASE WHEN e.category = 'all categories' THEN 1 ELSE 2 END,
         e.measure, e.yr, e.grain, e.category;
GO

WITH l AS (
    SELECT
        f.product_key,
        YEAR(MIN(f.order_date) OVER (PARTITION BY f.order_number)) AS yr
    FROM gold.fact_sales f
),
pk AS (
    SELECT
        product_key,
        MAX(CASE WHEN yr = 2011 THEN 1 ELSE 0 END) AS sold_2011,
        MAX(CASE WHEN yr = 2012 THEN 1 ELSE 0 END) AS sold_2012,
        MAX(CASE WHEN yr = 2013 THEN 1 ELSE 0 END) AS sold_2013
    FROM l
    GROUP BY product_key
),
prod AS (
    SELECT
        pk.sold_2011, pk.sold_2012, pk.sold_2013,
        p.product_number                                       AS pn,
        p.category,
        p.subcategory,
        CASE WHEN CHARINDEX('-', p.product_number, 4) > 0
             THEN LEFT(p.product_number, CHARINDEX('-', p.product_number, 4) - 1)
             ELSE p.product_number END                         AS model,
        CASE WHEN CHARINDEX('- ', RTRIM(p.product_name)) > 0
             THEN RTRIM(LEFT(RTRIM(p.product_name),
                             LEN(RTRIM(p.product_name)) - CHARINDEX(' -', REVERSE(RTRIM(p.product_name))) - 1))
             ELSE RTRIM(p.product_name) END                    AS stem,
        CASE WHEN p.product_number LIKE '[A-Z][A-Z]-[A-Z0-9][A-Z0-9][A-Z0-9][A-Z0-9]'
               OR p.product_number LIKE '[A-Z][A-Z]-[A-Z0-9][A-Z0-9][A-Z0-9][A-Z0-9]-[A-Z0-9]'
               OR p.product_number LIKE '[A-Z][A-Z]-[A-Z0-9][A-Z0-9][A-Z0-9][A-Z0-9]-[A-Z0-9][A-Z0-9]'
             THEN 1 ELSE 0 END                                 AS form_ok
    FROM pk
    LEFT JOIN gold.dim_products p ON p.product_key = pk.product_key
),
w1 AS (
    SELECT
        prod.*,
        COUNT(*)     OVER (PARTITION BY model)                        AS products_in_model,
        ROW_NUMBER() OVER (PARTITION BY model ORDER BY pn)            AS rn_in_model,
        DENSE_RANK() OVER (PARTITION BY model ORDER BY stem)          AS dr_stem,
        DENSE_RANK() OVER (PARTITION BY model ORDER BY category)      AS dr_category,
        DENSE_RANK() OVER (PARTITION BY model ORDER BY subcategory)   AS dr_subcategory,
        DENSE_RANK() OVER (PARTITION BY stem ORDER BY model)          AS dr_model_of_stem
    FROM prod
),
w2 AS (
    SELECT
        w1.*,
        MAX(dr_stem)          OVER (PARTITION BY model) AS stems_in_model,
        MAX(dr_category)      OVER (PARTITION BY model) AS categories_in_model,
        MAX(dr_subcategory)   OVER (PARTITION BY model) AS subcategories_in_model,
        MAX(dr_model_of_stem) OVER (PARTITION BY stem)  AS models_of_stem
    FROM w1
),
t AS (
    SELECT
        COUNT(*)                                                                    AS products,
        COUNT(DISTINCT model)                                                       AS models,
        SUM(CASE WHEN rn_in_model = 1 THEN products_in_model ELSE 0 END)            AS products_over_models,
        SUM(sold_2011)                                                              AS active_2011,
        SUM(sold_2012)                                                              AS active_2012,
        SUM(sold_2013)                                                              AS active_2013,
        COUNT(DISTINCT CASE WHEN stems_in_model > 1 OR categories_in_model > 1
                                 OR subcategories_in_model > 1 THEN model END)      AS models_failing,
        COUNT(DISTINCT CASE WHEN models_of_stem > 1 THEN stem END)                  AS stems_in_more_than_one_model,
        SUM(CASE WHEN form_ok = 0 THEN 1 ELSE 0 END)                                AS numbers_not_of_form
    FROM w2
)
SELECT
    c.check_name,
    c.actual_value,
    c.expected_value,
    CASE WHEN c.actual_value = c.expected_value THEN 'OK' ELSE 'MISMATCH' END AS status
FROM t
CROSS APPLY (VALUES
    ('D3 products with sales',                                   CAST(products AS BIGINT),                     CAST(130 AS BIGINT)),
    ('D3 models',                                                CAST(models AS BIGINT),                       47),
    ('D3 products summed over models',                           CAST(products_over_models AS BIGINT),         130),
    ('D3 active products 2011 (Q4 E1)',                          CAST(active_2011 AS BIGINT),                  37),
    ('D3 active products 2012 (Q4 E1)',                          CAST(active_2012 AS BIGINT),                  80),
    ('D3 active products 2013 (Q4 E1)',                          CAST(active_2013 AS BIGINT),                  102),
    ('D3 models failing a rule check',                           CAST(models_failing AS BIGINT),               0),
    ('D3 name stems in more than one model',                     CAST(stems_in_more_than_one_model AS BIGINT), 0),
    ('D3 product numbers not of the form PP-CCCC or PP-CCCC-SS', CAST(numbers_not_of_form AS BIGINT),          0)
) c(check_name, actual_value, expected_value);
GO

WITH l AS (
    SELECT
        f.product_key,
        YEAR(MIN(f.order_date) OVER (PARTITION BY f.order_number)) AS yr,
        CAST(f.sales_amount AS BIGINT)                             AS revenue
    FROM gold.fact_sales f
),
py AS (
    SELECT product_key, yr, SUM(revenue) AS revenue
    FROM l
    WHERE yr BETWEEN 2011 AND 2013
    GROUP BY product_key, yr
),
r AS (
    SELECT
        py.yr, py.revenue, p.product_number AS pn,
        ROW_NUMBER() OVER (PARTITION BY py.yr ORDER BY py.revenue DESC, p.product_number) AS rk
    FROM py
    LEFT JOIN gold.dim_products p ON p.product_key = py.product_key
),
q4 AS (
    /* The 10 largest products of each year as printed in Q4 section E3.
       product_number is the natural key (Known pitfalls). */
    SELECT yr, pn
    FROM (VALUES
        (2011, 'BK-R93R-48'), (2011, 'BK-R93R-62'), (2011, 'BK-R93R-52'), (2011, 'BK-R93R-56'), (2011, 'BK-R93R-44'),
        (2011, 'BK-M82B-44'), (2011, 'BK-M82S-38'), (2011, 'BK-M82B-48'), (2011, 'BK-M82B-38'), (2011, 'BK-M82S-44'),
        (2012, 'BK-M68B-46'), (2012, 'BK-M68B-42'), (2012, 'BK-R89R-48'), (2012, 'BK-R89B-52'), (2012, 'BK-M68S-46'),
        (2012, 'BK-R89R-58'), (2012, 'BK-M68S-38'), (2012, 'BK-M68S-42'), (2012, 'BK-R89R-44'), (2012, 'BK-M68B-38'),
        (2013, 'BK-M68B-42'), (2013, 'BK-M68S-38'), (2013, 'BK-M68B-38'), (2013, 'BK-M68B-46'), (2013, 'BK-M68S-46'),
        (2013, 'BK-M68S-42'), (2013, 'BK-T79U-46'), (2013, 'BK-R79Y-40'), (2013, 'BK-T79Y-46'), (2013, 'BK-R79Y-42')
    ) v(yr, pn)
),
t AS (
    SELECT
        r.yr,
        SUM(CASE WHEN r.rk <= 10 THEN r.revenue ELSE 0 END)                    AS top10_revenue,
        SUM(CASE WHEN r.rk <= 10 AND q4.pn IS NOT NULL THEN 1 ELSE 0 END)      AS top10_in_q4_list
    FROM r
    LEFT JOIN q4 ON q4.yr = r.yr AND q4.pn = r.pn
    GROUP BY r.yr
)
SELECT
    c.check_name,
    c.actual_value,
    c.expected_value,
    CASE WHEN c.actual_value = c.expected_value THEN 'OK' ELSE 'MISMATCH' END AS status
FROM t
CROSS APPLY (VALUES
    ('D4 product-grain top-10 revenue ' + CAST(t.yr AS VARCHAR(4)) + ' (Q4 E2)',
        CAST(t.top10_revenue AS BIGINT),
        CAST(CASE t.yr WHEN 2011 THEN 6431507 WHEN 2012 THEN 3750973 WHEN 2013 THEN 7298360 END AS BIGINT)),
    ('D4 product-grain top 10 ' + CAST(t.yr AS VARCHAR(4)) + ': products in the Q4 E3 list',
        CAST(t.top10_in_q4_list AS BIGINT),
        CAST(10 AS BIGINT))
) c(check_name, actual_value, expected_value)
ORDER BY c.check_name;
GO
