# Q7 plan: composition by category, subcategory, product and model

**Status: revised after the conclusions-reviewer pass (`analysis/reviews/07_plan_review.md`) and the author's answers; approved by the author (plan, register row, decision 7.13 and script name).** Script: `analysis/07_composition.sql`. No sections beyond those listed in section 6.

## 1. Business question

Register wording today (Q7, proposed): "Composition: which categories, subcategories and products drive revenue and units sold?" It uses "drive", which the project does not use (a share of revenue or units does not show what drives anything).

Reworded question (the register row, the script header and the findings heading quote it):

"Which categories, subcategories, products and product models account for the largest shares of units sold and of revenue in each year, and how do the largest products regroup when products sharing the prefix and code of `product_number` are counted as one model (decision 7.13)?"

Register "Why it would matter": "Original question 2. Q2 described the mix only as it relates to AOV and Q4 ranked products by revenue only, at the grain of `product_number`; Q4 noted (Uncertainty) that product numbers differing only in a suffix may be one model. Q7 adds units next to revenue by subcategory, product and model, and fixes the model rule (decision 7.13). Descriptive only."

Claims are descriptive. A share of units or revenue is not popularity, profitability or demand; revenue combines price and volume and sums amounts across countries (currency unknown, 7.11). Findings avoid "drive", "key", "best-selling" as a judgement, "popular", "depend".

## 2. What is already answered, and what is cited or reprinted

Read before the plan: findings Q2 and Q4 and their saved outputs.

* **Category shares of units and revenue by year: cited, not recomputed.** Q2 section C prints `share_units_pct` and `share_revenue_pct` for each category and year (for example 2013: Accessories 65.2% of units and 4.1% of revenue; Bikes 18.4% and 93.9%; Clothing 16.5% and 2.0%). Q4 section F repeats the revenue shares. Q7 checks its own category totals against Q2 C (section D) but prints no category share section.
* **Subcategory shares: new section B.** Q2 E2 prints lines and revenue by subcategory and year, not units, and E1 has units only for the whole dataset, so no saved output has subcategory unit shares by year. Section B prints them, with revenue shares, for 2011-2013.
* **The 10 largest products by revenue per year, at product grain:** Q4 section E3. **Reprinted at product grain in C1 and checked against Q4 E2/E3** (section D).

## 3. What is new in Q7

1. **Subcategory units next to revenue** by year (section B).
2. **The model rule** (decision 7.13): how the 130 products with sales group into models, with every case the rule does not fit (section A).
3. **Units as a ranking measure:** the largest products and models by units, next to the largest by revenue (Q4 ranked by revenue only).
4. **The regrouping:** for each year, the largest products and models by revenue and by units, with the number of products per model and the months with sales.

## 4. Data, grain and the model rule

* `gold.fact_sales` (order line; 0 lines without a product, checked before the plan), `gold.dim_products` (295 current versions, 130 with sales: Accessories 22, Bikes 88, Clothing 20).
* Columns of `gold.dim_products` (`scripts/gold/ddl.sql`): `product_key`, `product_id`, `product_number`, `product_name`, `category_id`, `category`, `subcategory`, `maintenance`, `cost`, `product_line`, `start_date`. There is no model column.
* Years 2011, 2012, 2013 by the order-level date (7.1, 7.2); the 2010 tail, January 2014 and the undated orders are context rows in the reconciliation only.

**What the data shows (read-only list of the 130 products with sales, before the plan; section A reproduces it):**

* On the 130 products with sales, `product_number` has the form `PP-CCCC` or `PP-CCCC-SS`: a two-letter prefix, a code, and for some products a third segment. The other 165 rows of the dimension (no sales) were not inspected and are not used.
* Where a third segment exists, the product name ends with the corresponding attribute (size, colour, volume): a frame size for Bikes (`BK-M68B-42` "Mountain-200 Black- 42"), a clothing size (`LJ-0192-X` "Long-Sleeve Logo Jersey- XL"), a helmet colour (`HL-U509-B` "Sport-100 Helmet- Blue"; the black helmet is `HL-U509` with no third segment), or a volume (`HY-1023-70` "Hydration Pack - 70 oz.", the only product with that code). The letters are not a uniform code across categories (`B` is Blue in `HL-U509-B` and Black in `BK-M68B`).
* For Bikes, products of different colours have different codes (`BK-M68B` "Mountain-200 Black", `BK-M68S` "Mountain-200 Silver").

**Rule (decision 7.13): model = the first two segments of `product_number`** (prefix and code; the third segment, if any, is dropped). Pre-plan counts, to be confirmed in section A: 130 products with sales fall into 47 models (Accessories 20, Bikes 20, Clothing 7). Of the 47, 27 hold more than one product (Bikes 20, with 3 to 6 sizes; Clothing 6, with 2 to 4 sizes; Accessories 1, the helmet with 3 colours) and 20 hold one product (Accessories 19, Clothing 1).

**Cases the rule does not fit cleanly (listed in section A and in 7.13):**

1. **Colour is treated differently by category.** Helmet colours are merged (`HL-U509`, `-B`, `-R` become one model), because the source puts the colour in the suffix. Bike colours stay separate (`BK-M68B` and `BK-M68S` are two models), because the source puts the colour in the code. The rule follows the source's coding, not a definition of "model". A coarser bike grain that merges colours is possible; it is not computed in Q7.
2. `HY-1023-70` has a volume suffix but is the only product of its code; the rule makes it a one-product model.
3. **Rule checks (section A2).** Against false merges: within a model, the name stem (the product name before its last "- ") must be the same for every product, and category and subcategory must be the same. A name with no "- " (for example `PK-7098` "Patch Kit/8 Patches") is its own stem; all such products are one-product models. Against false splits: A2 also prints every name stem that occurs in more than one model (expected 0 from the pre-plan list). Format: A2 prints every product whose `product_number` does not match `PP-CCCC` or `PP-CCCC-SS` (expected 0).

Product attributes come from the current version (295 rows; the fact table joins on `product_number`, decision 1), so the category and name are the current ones. A product relaunched under a new number is a different product and, if its code changed, a different model (Q2 product-identity caveat).

## 5. Definitions and reading rules

* **Units** = `SUM(quantity)`; **revenue** = `SUM(sales_amount)` (currency unknown; sums across countries, as in every earlier analysis); **lines** = fact rows.
* **Shares** are shares of the year's total for that measure. Shares are read **within a year only**. Comparisons across years are not read: the catalog changes (Accessories and Clothing appear in December 2012, Q2 observation 3; 49 products first sold in December 2012 and 37 in January 2013, Q2 section G4), N of products changes (37, 80, 102, Q4 E1), and the 2011 and 2012 figures are all or nearly all Bikes.
* **Ranks:** within a year, by revenue and separately by units, at product grain and at model grain. Ties are broken by `product_number` (or model) and flagged. **Ties at the cut boundary** are defined explicitly: for the 10th item, the output prints how many items in the year have the same value as it, and how many of those rank below 10 (outside the list).
* **Months with sales:** for each product and each model in a ranking, the number of distinct months of the year with at least one line (order-level date), and the first and last month. **Ranks are not adjusted for time on sale.** In 2012 the 19 Accessories and 11 Clothing products sold only in December (Q2 G2), and products first sold in December 2012 or January 2013 had different exposure (Q2 G4); a model can also combine products that entered at different times.
* **Products per model** is printed in every model-grain ranking. **Model-grain ranks depend on how many variants the source codes under one code:** a model with many sizes or colours (bikes, clothing, the helmet) can rank higher than a one-product Accessories model with fewer units per product.
* **Cuts with k ≥ N:** a top-10 list is printed with N at its grain and the equal-distribution reference k / N. When N ≤ 10, the list holds every item and its share is 100% by construction; it is printed but not read.
* **Revenue per unit** by product and model is printed. It shows how the two rankings relate (revenue = units × revenue per unit) and is not read as a price: it mixes sizes, months and countries (7.11), and price changes within the year (Q2 I). For example, in 2012 `BK-R89R-58` has revenue per unit 376,087 / 172 = 2,186.6 against 388,437 / 159 = 2,443.0 for `BK-R89R-48` (Q4 E3).
* No minimum size is needed: these are counts and sums of a population, read within a year, with N always shown.

## 6. Sections

| Section | Content | Grain |
|---|---|---|
| A1 | The model rule applied to the 130 products with sales: per model, category, subcategory, number of products, the product numbers, name stem, and the rule checks (one name stem, one category, one subcategory per model). Counts by category: products, models, models with more than one product | model |
| A2 | Exceptions: models that fail a rule check; name stems in more than one model; product numbers not matching `PP-CCCC` or `PP-CCCC-SS`; products with a third segment whose model has one product (`HY-1023-70`) | exception |
| B | Subcategory × year (2011-2013): lines, units, revenue, share of the year's units and of the year's revenue, products sold; N subcategories with sales in the year | subcategory × year |
| C1 | Per year: the 10 largest products and the 10 largest models by revenue, with revenue, units, share of the year's revenue and of the year's units, revenue per unit, products per model, months with sales (count, first, last), rank and tie flag; N and k / N at each grain; ties at the cut boundary | year × grain × rank |
| C2 | The same by units | year × grain × rank |
| D | Control totals | check |

**Control totals (OK / MISMATCH):**
* Lines 60,398; orders 27,659; revenue 29,356,250; units 60,423; fact lines without a product = 0.
* Products with sales = 130; models = 47; the products of the models add to 130.
* Revenue by year at product grain, at model grain and at subcategory grain each equal 7,075,088 / 5,842,231 / 16,349,836 (Q1 section A); units by year at each grain equal 2,216 / 3,397 / 52,823 (Q1 section A).
* Revenue and units by category and year at model grain and at subcategory grain equal Q2 section C (each model has one category).
* Active products per year 37 / 80 / 102 (Q4 E1).
* Product-grain top-10 revenue per year equals 6,431,507 / 3,750,973 / 7,298,360 (Q4 E2), and the product numbers of C1 at product grain by revenue equal Q4 E3.
* Models failing a rule check = 0; name stems in more than one model = 0; product numbers not matching the form = 0.

## 7. Caveats the findings must carry

* **Revenue sums countries; the currency is unknown** (7.11). Units are currency-free, which is why units are shown next to revenue.
* **Within a year only.** The catalog and the number of products change between years; cross-year comparison of shares is not read.
* **Ranks are not adjusted for time on sale** (months with sales are printed).
* **Current product versions** (295 of 397 Silver rows); category and name are the current ones (Q2).
* **The model rule follows the source's coding.** Colour is merged for helmets and kept for bikes, and model-grain ranks depend on how many variants the source codes under one code. A coarser bike grain that merges colours is possible and is not computed in Q7. A relaunch under a new code is a new model.
* **A share is price × volume**, not a measure of popularity or profitability; cost is the current version's and is not analysed.
* **The data may reflect how it was produced** (abrupt appearances of products in December 2012, Q2).

## 8. Decisions

**The author's decisions (after the plan review):**
* Subcategory units: add section B (units and revenue shares by subcategory and year). Category shares stay cited from Q2 C.
* Headline grain: the rule (colour kept for bikes). The colour-merged bike sensitivity (B4) is dropped; the caveats mention that grain without a figure.
* Months with sales per product and per model are added to the rankings, with the reading rule "ranks are not adjusted for time on sale".
* Reviewer points applied: required 1-8, optional 9, 10, 11, 12. The question uses the reviewer's wording (point 12).

**Approved by the author:** this plan, the register row, the script name `analysis/07_composition.sql`, and decision 7.13 as written:

> ### 7.13 Product models
>
> **Observed.** `gold.dim_products` has no model column. On the 130 products with sales, `product_number` has the form `PP-CCCC` or `PP-CCCC-SS`. Where the third segment exists, the product name ends with the corresponding attribute (size, colour, volume): a frame size for Bikes, a size for Clothing, a colour for helmets (`HL-U509-B`, `HL-U509-R`; the black helmet is `HL-U509`), a volume for one hydration pack (`HY-1023-70`). The letters are not a uniform code across categories (`B` is Blue in `HL-U509-B` and Black in `BK-M68B`). For Bikes, products of different colours have different codes (`BK-M68B` Mountain-200 Black, `BK-M68S` Mountain-200 Silver).
>
> **Decision.** For analyses at model grain, a product's model is the first two segments of its `product_number` (prefix and code); a third segment is dropped. Attributes come from the current product version, as in 7.8. Every model must have one category, one subcategory and one name stem (the product name before its last "- "), no name stem may occur in more than one model, and every product number must have the form above; the analysis that uses the rule checks this and prints any exception.
>
> **Justification.** Q4 noted (Uncertainty) that product numbers differing only in a suffix may be one model. The rule uses only the source's own coding and needs no list maintained by hand. It follows that coding where it is uneven: helmet colours are merged and bike colours are not, so model-grain ranks depend on how many variants the source codes under one code; a coarser bike grain that merges colours is possible and is not used. A product relaunched under a new code is a new model.

The counts (products and models by category, models with more than one product) are added to 7.13 after the run, citing Q7 section A.

If a section D check is not OK, or a model fails a rule check, work stops and the author is told before any findings are written.

*Change made after the run:* the findings give one figure for bikes with their colours merged, in Inference 1: `BK-M68B` and `BK-M68S` together have 1,249 + 1,204 = 2,453 units in 2013. The plan said that grain would be mentioned without a figure. Reason: the conclusions-reviewer (`analysis/reviews/07_findings_review.md`, point 1) showed that the 2013 model lists share no model only because the rule keeps bike colours apart, and the sum is derived from the saved output (section C1). Decided by the author. No colour-merged ranking is computed.

**Reviewer-driven changes** (`analysis/reviews/07_plan_review.md`), one line each with its reason:
1. Point 1: the multi-product count is corrected to 27 (20 single-product), labelled pre-plan and confirmed in A1; reason: the draft's 33 / 14 did not match its own breakdown.
2. Point 2 (option b, author's choice): new section B with units and revenue shares by subcategory and year; reason: no saved output has subcategory unit shares by year, so they could not be cited.
3. Point 3: months with sales (count, first, last) added to C1/C2, with the reading rule "ranks are not adjusted for time on sale"; reason: products and models were on sale for different numbers of months within a year.
4. Point 4: products per model printed in every model-grain ranking, with a reading rule that model-grain ranks depend on how many variants share a code; B4 dropped by the author's decision instead of being "printed but not read"; reason: the uneven colour rule changes the mixed-category rankings.
5. Point 5: 7.13 "Observed" now says "ends with the corresponding attribute", limits the form to the 130 products with sales, states that letters are not a uniform code, and "Q4 noted (Uncertainty)"; reason: the draft said more than was observed.
6. Point 6: A2 adds name stems in more than one model (false splits) and product numbers not matching the form, both with control totals; the B4 checks lapse because B4 is dropped, and the claim that the last letter of a bike code is the colour is removed; reason: the draft checked only false merges and left that claim unchecked.
7. Point 7: revenue per unit "shows how the two rankings relate", is illustrated with Q4 E3 revenue per unit instead of cost, and is said to mix sizes, months and countries; reason: an identity is not an explanation, and cost is not a realized price.
8. Point 8: a top-10 list with N ≤ 10 is printed but not read, and k / N is printed at each grain; reason: a list holding every item has a share of 100% by construction.
9. Point 9: B3 (top 1/5/10 shares at two grains) dropped; reason: not needed to answer the question, and it repeated Q4 E2 at product grain.
10. Point 10: Q4 E2/E3 described as "reprinted at product grain and checked" instead of "cited"; reason: the draft both cited and reprinted them.
11. Point 11: units by year listed (2,216 / 3,397 / 52,823), a category × year check against Q2 C added, and ties at the cut boundary defined; reason: the control totals were incomplete and the tie count was ambiguous.
12. Point 12: question reworded to "products sharing the prefix and code of `product_number`"; reason: "differ only in their last suffix" did not describe the rule (`HL-U509` has no suffix).

## 9. Definition of done (from `CLAUDE.md`)

Header, control totals with OK / MISMATCH, run with `scripts\run_analysis.ps1 -Script analysis\07_composition.sql -DatabaseName DataWarehouse_Test`, saved output, a Q7 section in `findings.md` checked by `findings-verifier` (at most 3 passes, saved to `analysis/reviews/07_findings_verifier.md`) and then the `conclusions-reviewer` once (saved to `analysis/reviews/07_findings_review.md`), and the register row, README table, Current status and decision 7 (7.13) updated. No commits unless asked.

Out of scope: price–mix decomposition (Q2 left it as a separate extension), cost or margin, products by country (currency, 7.11), cross-year trends in shares, a colour-merged bike grain, changes to Silver or Gold, any use of `DataWarehouse`.
