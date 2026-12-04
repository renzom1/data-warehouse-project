# CLAUDE.md

## Project

Portfolio project: a SQL Server data warehouse (Bronze → Silver → Gold, star schema in Gold) and an analytical layer that answers business questions with SQL on top of Gold.

Goal: show the full path from raw CSV data to reliable modeled data to defensible insights. A smaller analysis with a clear question and sound method beats many superficial ones.

## Current status

Update this section at the end of every task, so the next session starts from here.

- **Pipeline and reproducibility: done.** The warehouse rebuilds from the repository ([README, "Reproducible rebuild"](README.md#reproducible-rebuild)). The CSV line-terminator fix is [decision 6](docs/decisions.md#6-source-csv-line-terminators-and-completeness-of-bronze-ingestion). Do not re-validate the rebuild unless a pipeline script or source file changes.
- **Analysis:**
  - Q0 data profile: done ([`analysis/00_data_profile.sql`](analysis/00_data_profile.sql), conventions in [decision 7](docs/decisions.md#7-analytical-conventions-established-by-the-data-profiling)).
  - Q1 revenue trends: done ([`analysis/01_revenue_trends.sql`](analysis/01_revenue_trends.sql), [`analysis/findings.md`](analysis/findings.md#q1-how-have-revenue-units-and-orders-changed-over-time)).
  - Q2 product mix: done ([`analysis/02_product_mix.sql`](analysis/02_product_mix.sql), [`analysis/findings.md`](analysis/findings.md#q2-does-product-mix-help-explain-the-decline-in-aov), order classes in [decision 7.8](docs/decisions.md#78-order-classes-by-product-category)). The 2012→2013 AOV decline coincides with a large shift in product mix (Accessories/Clothing from Dec 2012), but the category mix does not account for all of it; the 2011→2012 step is not a category-mix effect and comes from the product mix within Bikes. No price–mix decomposition was done; it would be a separately approved extension. The section was revised after a conclusions-reviewer pass: the Bike subcategory counterfactual is shown under both weightings (shift +8.61 or +121.38), and a product-identity caveat was added. The customer question (do Bike customers also place the No bikes orders?) is answered in Q3: no customer has both.
  - Q3 repeat purchasing: done ([`analysis/03_repeat_purchasing.sql`](analysis/03_repeat_purchasing.sql), [`analysis/findings.md`](analysis/findings.md#q3-do-customers-place-a-second-order-how-quickly-and-who-buys-the-2013-no-bikes-orders), sequence rules in [decision 7.9](docs/decisions.md#79-repeat-purchase-sequence-rules)). For the 2011-2013 cohorts, no second order occurs before Q4 2012, so cohort differences are not read as cohort effects. The 2013 No bikes orders are not follow-on orders of Bike customers: in this data no customer has both a Bike order and a No bikes order, so they are two separate customer groups.
  - Q4 revenue concentration: done ([`analysis/04_revenue_concentration.sql`](analysis/04_revenue_concentration.sql), [`analysis/findings.md`](analysis/findings.md#q4-how-concentrated-is-revenue-what-share-of-revenue-is-accounted-for-by-the-highest-revenue-customers-and-products), customer groups in [decision 7.10](docs/decisions.md#710-customer-groups-by-bike-purchase)). In 2013 the top 20% of each customer group holds 38.5% (Bike) and 48.4% (No bikes) of the group's revenue, which may reflect prices and number of orders; customer figures for 2011-2012 reflect bike prices and are context only. The 10 largest products are Bikes every year; product shares change with the product grain.
  - Q5 geography: done ([`analysis/05_geography.sql`](analysis/05_geography.sql), [`analysis/findings.md`](analysis/findings.md#q5-how-are-customers-orders-and-revenue-distributed-across-countries-and-do-the-direction-of-the-aov-changes-20112012-and-20122013-and-the-2013-share-of-no-bikes-orders-hold-in-each-country), country attribution in [decision 7.11](docs/decisions.md#711-country-attribution)). The AOV fell inside every named country in both steps, so the total fall is not only a change in country mix; every named country has No bikes orders in 2013 (43.1% to 79.6% of its orders; Canada highest, with 2.56 orders per No bikes customer). Revenue is not compared across countries (currency unknown, decision 7.11).
  - Q6 demographics: done ([`analysis/06_demographics.sql`](analysis/06_demographics.sql), [`analysis/findings.md`](analysis/findings.md#q6-how-do-customers-compare-by-gender-marital-status-and-age-at-first-order-in-the-share-that-are-bike-customers-within-each-country-and-how-does-order-value-compare-by-gender-and-marital-status-within-each-customer-group-and-country), plan in [`analysis/06_plan.md`](analysis/06_plan.md), gender `N/A` in [decision 7.12](docs/decisions.md#712-gender-not-available), flag band revised in [decision 7.3](docs/decisions.md#73-suspicious-historical-birthdates)). Everything is read within one named country: the Bike share by attribute, and the 2013 AOV by gender and marital status within each customer group. Gender and marital-status differences have mixed signs. By age, the older band has the lower Bike share in 5 of 6 countries for 40-49 vs 50-59 and in 4 or 5 of 6 for 50-59 vs 60-69; the younger pairs differ by pair; these counts are not separated from when customers first ordered. Pooled figures mix country composition. Subagent reports are in [`analysis/reviews/`](analysis/reviews/).
  - Q7 composition: done ([`analysis/07_composition.sql`](analysis/07_composition.sql), [`analysis/findings.md`](analysis/findings.md#q7-which-categories-subcategories-products-and-product-models-account-for-the-largest-shares-of-units-sold-and-of-revenue-in-each-year-and-how-do-the-largest-products-regroup-when-products-sharing-the-prefix-and-code-of-product_number-are-counted-as-one-model-decision-713), plan in [`analysis/07_plan.md`](analysis/07_plan.md), product models in [decision 7.13](docs/decisions.md#713-product-models)). In 2013 the ten largest products by units are Accessories and Clothing, the ten largest by revenue are Bikes, and the lists share none. In 2011 and 2012 both lists hold only Bikes. In each year, several of the ten largest products by revenue are sizes of the same model. Model ranks follow the source coding, which merges helmet colours and keeps bike colours apart (decision 7.13).
- **Key findings page (Power BI): done** ([`reports/`](reports/)). It must be refreshed if the Gold layer changes.
- **Next:** no open questions in the register; new work needs a question confirmed with the author.

## Commands

Run from the repository root. Instance: `.\SQLEXPRESS`. All SQLCMD scripts require `DatabaseName` (no default).

```powershell
# Validate the database against the baseline (exit code 0 = OK)
scripts\validate.ps1 -DatabaseName DataWarehouse_Test

# Run an analysis: validates first, saves output to analysis/output/<name>.txt, fails on MISMATCH
scripts\run_analysis.ps1 -Script analysis\01_revenue_trends.sql -DatabaseName DataWarehouse_Test
```

Scripts: [`scripts/validate.ps1`](scripts/validate.ps1) (runs [`scripts/validate.sql`](scripts/validate.sql)) and [`scripts/run_analysis.ps1`](scripts/run_analysis.ps1).

If PowerShell blocks the scripts, run them through `powershell -NoProfile -ExecutionPolicy Bypass -File <script> ...`.

The full rebuild (8 scripts in order) is in the [README](README.md#execution-order). Values with a drive letter (`ProjectRoot`) must be quoted as `'ProjectRoot="C:\..."'` in Windows PowerShell 5.1.

## Databases

- **`DataWarehouse_Test`**: the validated, corrected build. **All analysis runs here** ([decision 7.7](docs/decisions.md#77-analytical-database)). Dropping and rebuilding it is allowed when testing the pipeline.
- **`DataWarehouse`**: the author's original database (pre-fix load). **Never write to it, reload it or drop it** without explicit authorization. [`validate.ps1`](scripts/validate.ps1) fails on it by design (4 known mismatches from [decision 6](docs/decisions.md#6-source-csv-line-terminators-and-completeness-of-bronze-ingestion)).
- Analysis scripts are read-only: `SELECT` only, no objects created or modified.

## Guardrails (hooks)

[`.claude/settings.json`](.claude/settings.json) runs two hooks. When one blocks, follow its message; do not work around it.

- [`scripts/hooks/guard.ps1`](scripts/hooks/guard.ps1) (before every shell command and file edit) blocks `sqlcmd`, `validate.ps1` and `run_analysis.ps1` against `DataWarehouse`, and any edit, move or deletion in `datasets/`. Both need the author.
- [`scripts/hooks/check_outputs.ps1`](scripts/hooks/check_outputs.ps1) (before finishing a turn) blocks while an `analysis/0N_*.sql` has no saved output or is newer than it. Run [`run_analysis.ps1`](scripts/run_analysis.ps1) for it; if that is not possible, say so to the author.

## Analytical conventions (mandatory)

Defined in [decision 7 of `docs/decisions.md`](docs/decisions.md#7-analytical-conventions-established-by-the-data-profiling). Apply them in every analysis without re-deriving them:

- **Window:** compare 2011–2013 only. The 2010 tail (29–31 Dec) and January 2014 (1–28 Jan) are context, never part of trends or year-over-year comparisons ([7.1](docs/decisions.md#71-main-analytical-period)).
- **Order date:** `MIN(order_date) OVER (PARTITION BY order_number)`. Lines with a NULL date inherit it. Only 2 orders (3 lines, revenue 34) are undated and are reported separately ([7.2](docs/decisions.md#72-order-level-date-for-temporal-analysis)).
- **Birthdates before 1924** (15 customers): keep them, and put them in a band defined by the birthdate, labelled `birthdate before 1924 (data-quality flag)` (by exact age 2 of them are 89 at the first order, so not `90+`). Age is measured at the first order, in completed years. Missing birthdate means "Unknown"; the 2 customers with no dated order are a separate `No dated order` row ([7.3](docs/decisions.md#73-suspicious-historical-birthdates), revised in Q6). Gender `N/A` (15 customers) is its own category, never imputed ([7.12](docs/decisions.md#712-gender-not-available)).
- **`create_date`** is a load date (2025–2026), not an acquisition date. Use the first order date for cohorts and tenure ([7.4](docs/decisions.md#74-meaning-of-create_date)).
- **Shipping/due dates** are constant offsets (+7 / +12 days). No fulfilment analysis ([7.5](docs/decisions.md#75-shipping-and-due-dates)).
- **Repeat purchase:** use cohorts by first-order year and "second order within N days" restricted to eligible customers, always reporting the eligible count. Never compare raw repeat rates across cohorts ([7.6](docs/decisions.md#76-repeat-purchase-cohorts)).
- **Metrics:** Revenue = `SUM(sales_amount)` (currency unknown). Order = distinct `order_number`. AOV = revenue / orders. The grain of `gold.fact_sales` is one order line.
- **Control totals:** 60,398 lines / 27,659 orders / revenue 29,356,250 / units 60,423 ([`docs/rebuild_baseline.md`](docs/rebuild_baseline.md)).

A new convention that affects how data is interpreted goes into [decision 7](docs/decisions.md#7-analytical-conventions-established-by-the-data-profiling) before it is used.

## Definition of done

### An analysis (Qn) is done when

0. Its question is registered in [`analysis/questions.md`](analysis/questions.md), and the header and the findings heading quote that wording.
1. `analysis/0N_<topic>.sql` has the standard header: business question, data required, grain, definitions, method, caveats, control totals, run command (copy the structure of [`01_revenue_trends.sql`](analysis/01_revenue_trends.sql)).
2. It ends with a control-totals section that prints `OK` / `MISMATCH` against the control totals, and every section's figures tie back to them.
3. It was run with [`scripts\run_analysis.ps1`](scripts/run_analysis.ps1) and passed, and `analysis/output/0N_<topic>.txt` is saved in [`analysis/output/`](analysis/output/).
4. [`analysis/findings.md`](analysis/findings.md) has a QN section with Observations / Inferences / Hypotheses / Uncertainty / Needs additional data. **Every number in it appears in the saved output** (or is derived from it with the arithmetic shown).
   - Before presenting the section, run the [`findings-verifier`](.claude/agents/findings-verifier.md) subagent on it ("verify section QN of analysis/findings.md"). Fix every `error` and `warning` it reports, then run it again on the whole section (not only the edited lines). `note` items do not block; fix them only when the fix is simple and adds no new claim.
   - **At most 3 verifier passes.** Stop earlier when a pass reports no `error` or `warning`. If the third pass still reports any, stop and give the author that report with what you fixed in each pass; the author decides. Each rewrite of interpretive text can add new issues, so check every fix (yours or the verifier's) against the output before applying it, and prefer removing or narrowing a claim over adding a new one.
   - Give the author the last verifier report.
   - Then run the conclusions-reviewer once on the whole section and apply only the points the author approves; the verifier is not re-run after these edits if its three passes are used.
   - Save every subagent report as returned in analysis/reviews/ (0N_plan_review.md, 0N_findings_verifier.md, 0N_findings_review.md) and give the author the path.
5. The question's row in [`analysis/questions.md`](analysis/questions.md) is moved to Answered with its one-line answer, the [README analysis table](README.md#analytical-layer) and [Current status](#current-status) are updated, as is [decision 7](docs/decisions.md#7-analytical-conventions-established-by-the-data-profiling) if a new convention was introduced.

Before writing a new analysis script, pick or add its question in [`analysis/questions.md`](analysis/questions.md), then present a short plan (question, metrics, method, expected sections) and wait for the author's OK. Run the conclusions-reviewer on the plan first and give the author its report. That plan is the main point of review. After it is approved, implement without stopping for small details.

### A pipeline change (Bronze / Silver / Gold / sources) is done when

1. It was rebuilt in `DataWarehouse_Test` ([README order](README.md#execution-order)).
2. `scripts\validate.ps1 -DatabaseName DataWarehouse_Test` passes. If an expected value changes on purpose, update [`scripts/validate.sql`](scripts/validate.sql) and [`docs/rebuild_baseline.md`](docs/rebuild_baseline.md) together and explain why.
3. The decision is recorded in [`docs/decisions.md`](docs/decisions.md) if it affects semantics, modeling or reproducibility.

## Known pitfalls

- `bronze.load_bronze` and `silver.load_silver` catch errors and only print them: `sqlcmd` can exit 0 after a failed load. Trust [`validate.ps1`](scripts/validate.ps1), not the exit code of a load.
- `BULK INSERT` silently drops a final CSV line that has no line terminator and ends with an empty field ([decision 6](docs/decisions.md#6-source-csv-line-terminators-and-completeness-of-bronze-ingestion)). Check row counts after replacing any source file.
- `COUNT(DISTINCT order_date)` ignores NULLs. 19 fact lines have a NULL `order_date`.
- Surrogate keys (`customer_key`, `product_key`) come from `ROW_NUMBER()` in views and are not stable ([decision 1](docs/decisions.md#1-implementing-the-gold-layer-with-views), [decision 2](docs/decisions.md#2-surrogate-keys-in-the-dimensions)). Never hardcode them; use `customer_id` / `product_number` to refer to specific entities.
- `gold.dim_products` holds current product versions only (`prd_end_dt IS NULL`): 295 of 397 Silver rows ([`scripts/gold/ddl.sql`](scripts/gold/ddl.sql)).
- After a join, compare row counts before and after to catch fan-out.
- **Do not join line-level rows to a Gold dimension view on its surrogate key when the dimension is large** (`gold.dim_customers`, 18,484 rows). The key is a `ROW_NUMBER()` and the join can recompute the view per row: Q3's first version ran for 18+ minutes in section A, and 40 seconds once the 60k lines were aggregated by `customer_key` first and the view was read only for a scalar check. Group by the fact table's key inside one query (never report or hardcode it) and check its 1:1 relation with the natural key (`customer_id`) once.
- **Reference a CTE built on the Gold views only once.** SQL Server does not materialize CTEs: every reference re-expands the view chain (including the `ROW_NUMBER()` in `gold.dim_*`), so a CTE used twice (e.g. a `LEFT JOIN` plus `WHERE x IN (SELECT ... FROM cte)`, or a self-join of a product × year CTE) doubles the cost, and Q2 sections took 20+ minutes this way. Aggregate once and derive the rest from that small result with window functions (`LAG`, `COUNT(...) OVER`, `GROUPING SETS`). Do not create temp tables or other objects (analysis is read-only).

## Where knowledge lives

| File | Contents | Update when |
|---|---|---|
| [`docs/decisions.md`](docs/decisions.md) | Architecture, modeling and analytical decisions with justification | A decision affects semantics, modeling, methodology or reproducibility |
| [`docs/rebuild_baseline.md`](docs/rebuild_baseline.md) | Expected counts and totals per layer | An expected value changes on purpose (together with [`scripts/validate.sql`](scripts/validate.sql)) |
| [`analysis/questions.md`](analysis/questions.md) | The business questions, their status and a one-line answer | A question is proposed or answered, or a later analysis changes an earlier answer |
| [`analysis/findings.md`](analysis/findings.md) | Results and how far each can be taken | Each analysis is completed |
| [`analysis/output/`](analysis/output/) | Saved output of each analysis script (evidence for findings) | Each analysis is run with [`run_analysis.ps1`](scripts/run_analysis.ps1) |
| This file, [Current status](#current-status) and [Known pitfalls](#known-pitfalls) | Where the project is, and traps worth remembering | End of every task / when a new trap is found |

When the author corrects a mistake, record the lesson where it will prevent a repeat: a pitfall in [Known pitfalls](#known-pitfalls), a convention in [decision 7](docs/decisions.md#7-analytical-conventions-established-by-the-data-profiling), or a check in [`scripts/validate.sql`](scripts/validate.sql).

## Working rules

- Ask before decisions that change architecture, analytical scope, data semantics, existing pipeline behavior, technology choices, or that are destructive or a large refactor. Otherwise act without asking about small details.
- Fix data problems at the layer where they originate (source, ingestion, transformation, modeling, or documentation); do not mask them downstream.
- Do not rewrite working components only because another approach exists. Change them when they block reproducibility, give wrong results, or depend on the author's machine.
- Gold is the source for business analysis. Bypassing it needs a documented reason.
- SQL first. Python or visualization only when they add something SQL cannot, and Power BI only to communicate findings.
- Point out issues, inconsistencies or better alternatives, but do not expand scope without a reason.
- In results, separate what the data shows, what can be inferred, what is uncertain, and what needs more data. No unsupported business claims.

## Conventions

- SQL: readable, one logical responsibility per script, `/* ... */` block comments that explain why. Make the question and metric definitions easy to find in analytical SQL.
- English for documentation, filenames and code.
- In sessions that edit the repository or run analyses, write to the author in English, in prose and short lists, without tables. In discussion-only chats, use the language the author writes in.
- Git: no commits unless asked. Check `git status` before significant changes. Keep changes focused. Commit messages describe the actual change.
