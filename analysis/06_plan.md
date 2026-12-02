# Q6 plan: demographics

**Status: approved by the author** (after review by the `conclusions-reviewer` subagent, [`reviews/06_plan_review.md`](reviews/06_plan_review.md)). Script: `analysis/06_demographics.sql`. No sections beyond those listed in section 6.

## 1. Business question

Register wording before Q6: "Demographics: do spending patterns differ by gender, marital status or age?"

Reworded (author's wording; the register row, the script header and the findings heading quote it):

"How do customers compare by gender, marital status and age at first order in the share that are Bike customers, within each country, and how does order value compare by gender and marital status within each customer group and country?"

Register "Why it would matter": "Shows whether the share of Bike customers (decision 7.10) and, within each customer group, the order value differ by the customer attributes in `gold.dim_customers`, compared inside each country so that neither the country mix nor the currency (7.11) is read as a difference by attribute. Descriptive only; no causal or profiling claim."

Claims are descriptive. No causal claim and no profiling claim: the findings never say that an attribute makes a customer buy more, less or something else, never describe "the typical" customer of a group, and never give segments names. Findings avoid "drive", "prefer", "tend to", "more likely to buy because", "profile", "persona", "consistent" and "in all countries" (section 3).

## 2. Data and grain

* `gold.fact_sales` (order line), `gold.dim_customers` (18,484 rows; `gender`, `marital_status`, `birthdate`, `country`), `gold.dim_products` (category, for the customer group and the order class).
* Result grain: attribute value x country x customer basis (section B); attribute value x country x customer group (section D).
* Attributes, as observed in a read-only `SELECT` on `DataWarehouse_Test` before the plan (counts only; section A reproduces them in the saved output):
  * **Gender:** Female 9,128; Male 9,341; `N/A` 15 (stored as `'n/a'`). Source: CRM, with the ERP value when CRM has `n/a`; `n/a` when neither has a value (decision 3, `scripts/gold/ddl.sql`).
  * **Marital status:** Married 10,011; Single 8,473; no `N/A`.
  * **Birthdate:** 16 NULL; 15 before 1924 (decision 7.3). Exact age at first order ranges from 24 to 97.
* **Seen before the plan:** the pre-plan counts also split each attribute value by customer group over the whole data, pooled across countries (gender, marital status, decade of age). That is the pooled whole-data version of section B. It was seen before the plan, and the age bands (70-89 merged) were chosen after seeing it. Only the by-country reading of B, the 2013-active basis, and section D are new. The findings say so.
* Attributes are the values in the source extract at an unknown date (no history, as country in 7.11). Marital status may not be the status at the time of the orders.
* Years: 7.1 and 7.2 (order-level date). Section D is 2013. 2011 and 2012 appear only as counts in A (every active customer is a Bike customer then, Q4 C1). January 2014, the 2010 tail and the 2 undated orders are context rows in the reconciliation only.
* Customer group: 7.10. Order class: 7.8. Country: 7.11 (`N/A` country printed, in every total, not a country, not in n).

## 3. Definitions

Inherited unchanged: 7.1, 7.2, 7.3 (revised after the run, see below), 7.8, 7.10, 7.11.

* **Age at first order:** exact completed years between `birthdate` and the customer's first dated order date (7.2): `DATEDIFF(year)` minus 1 if the birthday has not been reached on that date.
* **Age bands (fixed before the run, in this order):** under 30 (the youngest is 24); 30-39; 40-49; 50-59; 60-69; 70-89 (70s and 80s merged because the 80s have 42 customers); `birthdate before 1924 (data-quality flag)`; `Unknown: no birthdate`; `No dated order`.
  * **The flag band is defined by the birthdate, not by the computed age:** it holds exactly the 15 customers with a birthdate before 1924 (7.3; Q0 computes the same flag). By exact age 2 of them are 89 at the first order, so an age-defined `90+` band would not hold all 15. Section A prints the minimum and maximum exact age of the 15 and the maximum exact age of all other customers, so this is in the saved output.
  * `Unknown: no birthdate` holds the 16 customers with no birthdate (7.3). `No dated order` holds the 2 customers with no dated order (7.10), who have no first-order date. They are separate rows; section E checks that they do not overlap.
  * **Decision 7.3 is revised after the run**, citing `analysis/output/06_demographics.txt`, as an explicit "Revised in Q6: ..." entry (band defined by birthdate, renamed `birthdate before 1924 (data-quality flag)`, exact ages of the 15). The `CLAUDE.md` conventions line with "90+" is updated in the docs step.
* **Gender `N/A`:** decision 7.12 (section 8). Its own category, never imputed, always printed and in every total, never interpreted.
* **Bike share (section B, currency-free):** share of an attribute value's customers that are Bike customers (7.10), on two bases: whole data (18,484 customers) and customers active in 2013 (17,427). **Read only within each named country.** The pooled row (all countries) is printed as context and not read.
* **AOV (section D):** revenue / orders, 2013, within one country and one customer group. Read for gender and marital status only. **Revenue per customer** is printed and not read (it is orders per customer x AOV and so carries the start-month effect). **AOV by age band** is printed and not interpreted. Pooled rows (all countries) are printed with the flag "mixes countries, comparable only if amounts are in one currency, which the data cannot show" and are not read.
* **Summary rule, "k of n + range" (fixed before the run):**
  * **Gender and marital status (B and D):** for each comparison (Female vs Male, Married vs Single) and each basis (B) or customer group (D), the sign of the difference in each named country where both cells pass the minimum. Reported as "higher for X in k of n countries", with n the number of named countries where both cells pass (n excludes `N/A`), and next to it the range across those countries of the absolute difference and of the relative difference.
  * **Age (B only):** the same for each pair of adjacent bands in the order above (under 30 vs 30-39, 30-39 vs 40-49, ..., 60-69 vs 70-89), only where both bands pass the minimum in a country. A band that fails does not make its neighbours adjacent. The three non-age rows are never in a pair.
  * **Absolute differences:** in percentage points for the Bike share. For AOV the absolute difference is printed per country, but its range across countries is not computed, because it would compare amounts in possibly different currencies; only the range of the relative difference (%) is summarized.
  * **Wording:** with a full population and no threshold, the sign of a small difference is fragile. The findings state "k of n" with the range and do not use "consistent" or "in all" as a finding when the differences are small. No threshold for "small" is set, so the findings do not use these words at all.

## 4. Minimum sizes (declared before the run; Q6-specific, not in decision 7)

Reason: the data are the population, so the rule is about sensitivity, as in Q5 (a ratio on a few customers moves a lot with one customer).

* **Bike share (B):** a cell (attribute value x country x basis) is interpreted only if it has **at least 100 customers**.
* **AOV (D):** a cell (attribute value x country x group) is interpreted only if it has **at least 100 orders and at least 100 customers**.
* Smaller cells are printed with "not interpreted", never dropped. The flag band (15), `Unknown: no birthdate` (16), `No dated order` (2) and gender `N/A` (15) are below the minimum everywhere and never interpreted.
* **"Most" rule:** if more than half of the six named countries (4 or more) fail the minimum for a gender or marital-status comparison (in a basis or group), that comparison is not summarized, and I stop and ask the author before writing findings. For an adjacent pair of age bands, the pair is printed "not summarized" with no stop: the small cells of the 70-89 band are expected (397 customers in total over six countries), and stopping on them would not change the reading of the other pairs.
* Gender and marital cells by country on the whole-data basis: at least 305 customers per group. Age band x country cells are not known.

## 5. Method and performance

* Chain per section: lines -> one row per order (`customer_key`, order-level date, revenue, Bike-line flag) -> one row per customer (first dated order date, Bike flag over the whole data, active in 2013, 2013 orders and revenue) -> join `gold.dim_customers` **once**, on this 18,484-row aggregate, with `OPTION (HASH JOIN)` -> aggregate to attribute value x country x basis or group. Each CTE built on the Gold views is referenced once. `customer_key` is never reported or hardcoded; its 1:1 relation with `customer_id` is checked in E. No temp tables or objects; `SELECT` only; `DataWarehouse_Test` only.
* The pre-plan count query with this shape ran in about 7 seconds. A **10-minute stop applies to every section**.

## 6. Sections

| Section | Content | Grain |
|---|---|---|
| A1 | Customers by gender, marital status and age band: whole data (18,484) and active per year (2011, 2012, 2013), each split by customer group (7.10). The flag band, `Unknown: no birthdate`, `No dated order` and gender `N/A` printed and marked. Minimum and maximum exact age at first order of the 15 flag customers; maximum exact age of all other customers | attribute value x basis x group |
| A2 | Country composition of each attribute value, on both bases (share of the value's customers in each country and `N/A`) | attribute value x country |
| B | Bike share by attribute value within each country (and `N/A` country, and the pooled row as context), on both bases, with the minimum flags. Summary: gender and marital status, "k of n + range"; age, adjacent pairs, "k of n + range" | attribute value x country x basis |
| D | 2013, within each country and customer group: customers, orders, revenue, AOV, revenue per customer (printed, not read), for gender and marital status, with the minimum flags; the sign and the absolute and relative difference per country; "k of n" with the range of the relative difference. AOV by age band printed, not interpreted. Pooled rows printed with the currency flag | country x group x attribute value |
| E | Control totals (OK / MISMATCH) | check |

**Control totals (OK / MISMATCH):** lines 60,398; orders 27,659; revenue 29,356,250; units 60,423; customers 18,484; fact lines with no match in `gold.dim_customers` = 0; `customer_key` to `customer_id` 1:1 (distinct counts equal to 18,484); customers by gender add to 18,484 and `N/A` = 15; by marital status add to 18,484; by age band add to 18,484; flag band = 15 = customers with birthdate before 1924; `Unknown: no birthdate` = 16; `No dated order` = 2; overlap of `Unknown: no birthdate` and `No dated order` = 0; no customer outside the 15 is 90 or older by exact age; customer groups 9,132 + 9,352 = 18,484, overlap 0 (7.10); 2013-active customers 17,427 = 8,583 + 8,844 (Q4 A, C1), and the gender, marital-status and age-band partitions of the 2013-active customers each add to 17,427; 2011 / 2012 active customers 2,216 / 3,255 (Q4 A); in D, 2013 orders 21,287 and revenue 16,349,836 (Q1 A) in the gender and in the marital-status partition.

## 7. Caveats the findings must carry

* **Attributes are a snapshot** at an unknown extraction date (as 7.11 for country). Marital status may have changed; age is exact only if the birthdate is right; gender comes from CRM with an ERP fallback (decision 3).
* **Age is measured at the first order**, so for customers whose first order is before 2013 the band can be up to about 2 years younger than their age in 2013.

  *Correction made after the run:* "about 2 years" was too low. The gap is up to about 3 years (4 for the 14 customers whose first order is in the 2010 tail, Q3 section A), because first orders start on 2010-12-29 and age is counted in completed years (findings-verifier passes 2 and 3, [`reviews/06_findings_verifier.md`](reviews/06_findings_verifier.md)). The findings carry the corrected caveat.
* **Group first.** In 2013 orders that contain a Bike have an AOV of 1,624.09 against 50.64 for No bikes orders (Q2 section H). This is why the AOV is read within a customer group.
* **Country and currency.** Every comparison is read within one named country; the currency is unknown (7.11).
* **Start month.** Revenue per customer is not read because it depends on when in 2013 a customer started (12,521 first-time customers in 2013, Q3 section A). AOV is not stratified by start period; a within-country AOV difference may still coincide with a different start composition, which the output does not show.
* **Attributes overlap** (for example age and marital status), and there is no model that separates them, so a difference by one attribute is not attributed to that attribute.
* **No sampling inference.** The data are the population of this extract; differences are described, not tested.
* **Flag and missing rows** (`birthdate before 1924 (data-quality flag)`, `Unknown: no birthdate`, `No dated order`, gender `N/A`) are not real segments.
* **The pattern may reflect how the data was produced** (Q3 found complete separation of the two groups; Q2 found abrupt appearances of products).

## 8. Decisions

Author's decisions (approved: the plan, the five planner's additions, decision 7.12 as written, the register text and the script name `analysis/06_demographics.sql`):

* **Scope cut, to keep Q6 small:** orders per customer, the share with 2+ orders, the start-period strata (former C1, C2) and the three-attribute cross-tab (former A3) are dropped. Q6 keeps the Bike share by attribute within country (B) and the AOV within country and group for gender and marital status (D).
* The reworded question and register row (section 1).
* The flag band renamed `birthdate before 1924 (data-quality flag)`, and 7.3 revised after the run as an explicit "Revised in Q6" entry citing the saved output.
* The three docs items (note on the Q1-Q3 headings in `questions.md`, the `0N_plan.md` files in the README tree, "Write to the author in English." in the `CLAUDE.md` Conventions) and the line on saving subagent reports in the Definition of done are a separate third commit after Q6, "Update working conventions", outside this plan.

**New decision 7.12 (text for approval before the run; the counts by group and 2013 are added after the run, citing Q6 section A):**

> ### 7.12 Gender not available
>
> **Observed.** In `gold.dim_customers`, `gender` is taken from CRM and, when CRM has `n/a`, from ERP (decision 3, `scripts/gold/ddl.sql`). 15 customers have no value in either source. The stored value is `'n/a'`; the Q0 profile (`analysis/output/00_data_profile.txt`) and the analyses report it as `N/A`.
>
> **Decision.** For analyses by gender, `N/A` is its own category. It is never imputed (not from the first name, marital status or any other attribute), it is printed in every table by gender, and it stays in every total. It is too small to interpret and is never compared with Female or Male.
>
> **Justification.** Imputing gender would add an assumption the data cannot test and would move 15 customers into a group by guess. Keeping the category visible, as with country `N/A` (7.11), lets every table reconcile with the customer total.

**Reviewer-driven changes** (`conclusions-reviewer` report on the draft, [`reviews/06_plan_review.md`](reviews/06_plan_review.md); one line per point, with its reason):

* Point 1, applied: the Bike share is read only within each named country, with the pooled row as context. Reason: country moves the Bike share (41.8% to 60.0%, Q5 observation 7), so a pooled difference by attribute could be country composition.
* Point 2, applied: revenue per customer in D is printed and not read. Reason: it is orders per customer x AOV and so carries the start-month effect.
* Point 3, applied: age is read only as the direction between adjacent bands that pass the minimum, "k of n" with the range; AOV by age is printed, not interpreted. Reason: without a rule fixed before the run, the age x country tables invite choosing a pattern after seeing it.
* Point 4, applied: every "k of n" carries the range of absolute and relative differences, n excludes `N/A`, and "consistent" / "in all" are not used. Reason: with a full population and no threshold, the sign of a small difference is fragile and 6 of 6 can appear without a pattern.
* Points 5, 6 and 14, not applied: they concern orders per customer, the share with 2+ orders and the start-period strata, which the author's scope cut removed. Reason: the metrics they qualify are no longer in Q6.
* Point 7, applied: the flag band is defined by the birthdate, A prints the exact ages, and 7.3 is revised after the run citing the saved output. Reason: by exact age 2 of the 15 are 89, and a decision must cite saved evidence.
* Point 8, applied: `Unknown: no birthdate` (16) and `No dated order` (2) are separate rows, with an overlap check. Reason: 7.3 defines Unknown as no birthdate; merging them changes its meaning and assumes no overlap.
* Point 9, applied: the plan and the findings say the pooled whole-data Bike share by attribute was seen before the plan. Reason: it is a metric the plan reads, so it must not be presented as a new result.
* Point 10, applied: the question asks "how do ... compare" (author's wording). Reason: "do ... differ" on a full population with no threshold always answers "yes".
* Point 11, applied: before the run, 7.12 "Observed" cites only the 15 of the Q0 profile and the stored value `'n/a'` reported as `N/A`. Reason: decision 7 entries cite saved outputs; the 11 / 4 / 7 counts come from an unsaved query.
* Point 12, applied in part: E adds the 2013-active partitions (gender, marital status, age band) adding to 17,427 and the `customer_key` to `customer_id` 1:1 check. The C2 and A3 checks are dropped with those sections. Reason: every figure that is read must tie to a control total.
* Point 13, applied: the docs items are out of the Q6 plan and become a separate commit, "Update working conventions" (see Author's decisions above). Reason: they are not part of the Q6 analysis, and changes to `CLAUDE.md` are the author's decision (the author made it).
* Point 15, applied: caveat on age at first order (section 7). Reason: for customers from before 2013 the band can be up to about 2 years younger than their age in 2013.

Planner's additions (not from the reviewer; approved by the author):

* In D, the range across countries is summarized only for the relative AOV difference. Reason: the range of absolute AOV differences across countries would compare amounts in possibly different currencies (7.11).
* An adjacent age pair that fails the minimum in 4 or more countries is "not summarized", with no stop. Reason: small 70-89 cells are expected (397 customers over six countries) and would not change the reading of the other pairs.
* "Consistent" and "in all" are not used at all. Reason: the reviewer's rule depends on "small", for which no threshold is set.
* A D cell needs at least 100 orders and at least 100 customers. Reason: an AOV on many orders from few customers moves with one customer.
* A2 shows the country composition on both bases. Reason: B is read on both bases.

If a section E check is not OK, or the "most" rule applies to a gender or marital-status comparison, or a section exceeds 10 minutes, work stops and the author is told before any findings are written.

## 9. Definition of done (from `CLAUDE.md`)

Header, control totals with OK / MISMATCH, run with `scripts\run_analysis.ps1 -Script analysis\06_demographics.sql -DatabaseName DataWarehouse_Test`, saved output, a Q6 section in `findings.md` checked by `findings-verifier` (at most 3 passes, saved to `analysis/reviews/06_findings_verifier.md`) and then the `conclusions-reviewer` once (saved to `analysis/reviews/06_findings_review.md`), and the register row, README table, Current status and decision 7 (7.12 with its post-run counts, 7.3 revised) updated. No commits unless asked.

Out of scope: orders per customer and repeat purchasing by attribute, any model or test, changes to Silver or Gold, any use of `DataWarehouse`.
