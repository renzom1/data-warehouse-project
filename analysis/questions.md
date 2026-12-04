# Business questions

The register of the questions this analytical layer sets out to answer. Each question is worded once, here; the header of the analysis script and the heading of its section in [`findings.md`](findings.md) quote it.

* **Status:** `answered` (script run, findings written and verified), `open` (not started), `proposed` (candidate, scope not confirmed with the author).
* **Answer in one line:** only what the data shows, at the same level of certainty as `findings.md`. Anything inferred or hypothetical is marked as such, and the full qualification is in the findings section.
* Before writing a new script, add or pick its question here, then present the plan ([`CLAUDE.md`, Definition of done](../CLAUDE.md#definition-of-done)).
* Q1-Q3 were answered before this register existed, so their findings headings keep the earlier wording and do not quote the register's wording exactly.

## Answered

| ID | Business question | Script | Findings | Answer in one line |
|---|---|---|---|---|
| Q0 | Which data-quality facts and control totals does every other analysis depend on? (Not a business question; it fixes the conventions.) | [`00_data_profile.sql`](00_data_profile.sql) | [decision 7](../docs/decisions.md#7-analytical-conventions-established-by-the-data-profiling) | Conventions for the analysis window, order dating and cohorts; no business result. |
| Q1 | How have revenue, units and orders changed over time, and is there seasonality? Is revenue growth driven by more orders or by higher order value? | [`01_revenue_trends.sql`](01_revenue_trends.sql) | [Q1](findings.md#q1-how-have-revenue-units-and-orders-changed-over-time) | Orders and revenue diverge: orders grew in both year-over-year steps while AOV fell, so orders are not a stand-in for revenue. The cause of the AOV decline is not known. |
| Q2 | Could changes in the product mix help explain the decline in AOV, and does the mix change at the same time as the AOV steps? | [`02_product_mix.sql`](02_product_mix.sql) | [Q2](findings.md#q2-does-product-mix-help-explain-the-decline-in-aov) | The 2012→2013 AOV decline coincides with a large shift in product mix, but the category mix does not account for all of it; the 2011→2012 step is not a category-mix effect. An association, not a cause. The customer question left open in Q2 is answered in Q3. |
| Q3 | Do customers place a second order, how quickly, and does that differ by first-order year or by kind of first order? Are the 2013 No bikes orders first orders, or later orders of customers who already bought a Bike? | [`03_repeat_purchasing.sql`](03_repeat_purchasing.sql) | [Q3](findings.md#q3-do-customers-place-a-second-order-how-quickly-and-who-buys-the-2013-no-bikes-orders) | No customer has both a Bike order and a No bikes order, so the 2013 No bikes orders are not follow-on orders of Bike customers. Cohort differences are not read as cohort effects, because no second order occurs before Q4 2012. |
| Q4 | How concentrated is revenue: what share of revenue is accounted for by the highest-revenue customers and products? | [`04_revenue_concentration.sql`](04_revenue_concentration.sql) | [Q4](findings.md#q4-how-concentrated-is-revenue-what-share-of-revenue-is-accounted-for-by-the-highest-revenue-customers-and-products) | In 2013 the top 20% of each customer group holds 38.5% (Bike) and 48.4% (No bikes) of the group's revenue, which may reflect prices and number of orders; customer figures for 2011-2012 reflect bike prices. The 10 largest products are Bikes every year; product shares change with the product grain. |
| Q5 | How are customers, orders and revenue distributed across countries, and do the direction of the AOV changes 2011→2012 and 2012→2013 and the 2013 share of No bikes orders hold in each country? | [`05_geography.sql`](05_geography.sql) | [Q5](findings.md#q5-how-are-customers-orders-and-revenue-distributed-across-countries-and-do-the-direction-of-the-aov-changes-20112012-and-20122013-and-the-2013-share-of-no-bikes-orders-hold-in-each-country) | In every named country the AOV fell in both steps, the same direction as the total. Every named country has No bikes orders in 2013, at 43.1% to 79.6% of its orders (54.4% in total; Canada highest), with no threshold for 'same'. The United States and Australia hold the largest shares of customers and orders every year. Revenue by country is printed but not compared, because the currency is unknown. |
| Q6 | How do customers compare by gender, marital status and age at first order in the share that are Bike customers, within each country, and how does order value compare by gender and marital status within each customer group and country? | [`06_demographics.sql`](06_demographics.sql) | [Q6](findings.md#q6-how-do-customers-compare-by-gender-marital-status-and-age-at-first-order-in-the-share-that-are-bike-customers-within-each-country-and-how-does-order-value-compare-by-gender-and-marital-status-within-each-customer-group-and-country) | Within the six named countries, the gender and marital-status differences in the Bike share and in the 2013 AOV within each customer group have mixed signs (no comparison has one sign across the six countries). By age, the older band has the lower Bike share in 5 of 6 countries for 40-49 vs 50-59 and in 4 or 5 of 6 for 50-59 vs 60-69; the younger pairs differ by pair; these counts are not separated from when customers first ordered. Pooled figures mix country composition. Differences are described, not tested, and no reason is given. |
| Q7 | Which categories, subcategories, products and product models account for the largest shares of units sold and of revenue in each year, and how do the largest products regroup when products sharing the prefix and code of `product_number` are counted as one model (decision 7.13)? | [`07_composition.sql`](07_composition.sql) | [Q7](findings.md#q7-which-categories-subcategories-products-and-product-models-account-for-the-largest-shares-of-units-sold-and-of-revenue-in-each-year-and-how-do-the-largest-products-regroup-when-products-sharing-the-prefix-and-code-of-product_number-are-counted-as-one-model-decision-713) | In 2013 the ten largest products by units are Accessories and Clothing, the ten largest by revenue are Bikes, and the lists share none. In 2011 and 2012 both lists hold only Bikes. In each year, several of the ten largest products by revenue are sizes of the same model. Model ranks follow the source coding, which merges helmet colours and keeps bike colours apart (decision 7.13). |

## Proposed

Candidates, not commitments. Each needs its scope confirmed with the author before a plan is written.

None at the moment.

## Not pursued

* RFM segmentation. Not pursued: 11,619 of 18,484 customers have a single order, and in the 2011-2013 cohorts no second order occurs before Q4 2012 (Q3), so frequency and recency cannot be separated from when a customer started; the monetary part is close to Bike / No bikes (decision 7.10); and the currency is unknown (7.11).

## Original questions and what happened to them

The project started from six questions (wording translated from the author's Spanish list). The register above replaces that list; this table keeps the mapping so nothing is lost.

| # | Original question | Now |
|---|---|---|
| 1 | Sales evolution: is revenue growth due to more orders or a higher average value per order? | Q1, answered. |
| 2 | Composition: which categories, subcategories and products drive revenue and units sold? | Q7, answered. Reworded on purpose: "drive" became "account for the largest shares of", because a share does not show what drives revenue or units. Q2 covers the mix by category and subcategory only as it relates to AOV. |
| 3 | Concentration: what share of revenue depends on a small group of customers or products? | Q4, answered. Reworded on purpose: "depends on" became "is accounted for by", because a share of revenue does not show dependence. |
| 4 | Geography: how are customers and revenue distributed across countries? | Q5, answered. Reworded on purpose to add whether the Q1-Q2 patterns hold inside each country. |
| 5 | Demographics: are there differences in spending patterns by gender, marital status or age? | Q6, answered. Reworded on purpose: "spending patterns" became the share of Bike customers and the order value within each customer group, compared inside each country, because the customer group and the currency (decisions 7.10, 7.11) would otherwise be read as differences by attribute. |
| 6 | Recurrence: how many customers buy again, and how can they be segmented with RFM? | The first half became Q3, answered; RFM was not pursued (see Not pursued). |

Two questions in the register were not in the original list. Q2 came from the hypothesis Q1 left open (product mix and the fall in AOV). Q3 was reworded on purpose: the original "how many customers buy again" became a stronger question about the time to the second order by cohort and about the sequence of the 2013 No bikes orders, which tests the Q2 hypothesis.

## Maintenance

* New question: add the row here first, with status `proposed` or `open`.
* Analysis done: move the row to Answered with its script and findings link, and write the one-line answer from the findings.
* A later analysis changes what an earlier answer can claim: mark it `Under revision` in the answer cell until its findings section is updated.
