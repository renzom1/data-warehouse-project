findings-verifier, 2026-12-04, pass 1: section Q7 of `analysis/findings.md` against `analysis/output/07_composition.txt`.

Verified: C:\Users\renzo\Desktop\data-warehouse-project\analysis\findings.md section Q7 against C:\Users\renzo\Desktop\data-warehouse-project\analysis\output\07_composition.txt (cited Q2 section C and Q4 sections E1-E3 also checked)
Checked: about 270 numbers, about 55 qualitative claims, 4 links

| # | Severity | Where | Problem | Evidence | Suggested fix |
|---|---|---|---|---|---|
| 1 | warning | Hypotheses, item 1: "This may reflect a different list price for that size, or an error in the source." | Reads revenue per unit as a price signal. This breaks the section's own reading rule ("Revenue per unit is not read as a price") and the author's rule. The figures themselves are correct. | C1, 2012 product grain: `BK-R89R-58` 2186.55; `BK-R89R-48` and `BK-R89R-44` 2443.00. Model grain: `BK-R89B` 2185.55. The output has no list prices. | "This may reflect how the source recorded that product. Not tested." |
| 2 | warning | Uncertainty, item 1: "Nothing in the data says that the products of one code are one model for the business." | The universal "nothing" is too strong. The data does hold evidence that products of one code belong together: they share one name stem, one category and one subcategory. | A1: `distinct_stems` = 1 for all 47 models (for example the three `BK-M68B` products are all "Mountain-200 Black"). A2: 0 name stems in more than one model. | "The products of one code share one name stem (section A1), but the data has no model field that confirms they are one model for the business." |
| 3 | warning | Inference 3, heading: "is an effect of the source coding, not of the products" | "Not of the products" is overstated. First place comes from merging the colours together with the units those products sold. Merging alone does not give first place. | C2, 2013: `HL-U509-R` 2,147 + `HL-U509-B` 2,031 + `HL-U509` 1,997 = 6,175, against 4,085 for `WB-H098`. `LJ-0192` also merges 4 products and ranks 10. | "The helmet ranks first among the 2013 models by units only when its three colours are counted as one model." |
| 4 | warning | Inference 2: "This follows from the rule, which counts the sizes of a bike as one model." | The rule defines the grouping, but it does not by itself put the ten largest products into three, four or five models. That also needs several sizes of the same model to be among the ten largest. | A1: 88 Bike products form 20 models, so ten products could belong to up to ten models. C1, 2013: `BK-M68B` 3, `BK-M68S` 3, `BK-R79Y` 2, `BK-T79U` 1, `BK-T79Y` 1. | "These counts use the rule, which counts the sizes of a bike as one model." |
| 5 | note | Reading rules, item 3: "They reflect how many products the source codes under one code, so the number of products is shown next to each model." | The number shown is the products with sales in that year, not the products coded under the code. The two differ for two models listed in observation 4. | C1, 2012: `BK-T79U` 3 and `BK-R79Y` 3. A1: 4 products each. Script header: "Products in item = products with sales in that year". | "...so the number of products with sales in the year is shown next to each model." |

---

findings-verifier, 2026-12-04, pass 2: section Q7 of `analysis/findings.md` (whole section) against `analysis/output/07_composition.txt`, after the five pass 1 fixes.

Verified: C:\Users\renzo\Desktop\data-warehouse-project\analysis\findings.md section Q7 against C:\Users\renzo\Desktop\data-warehouse-project\analysis\output\07_composition.txt (cited Q2 and Q4 output sections also checked)
Checked: about 270 numbers, about 55 qualitative claims, 4 links

| # | Severity | Where | Problem | Evidence | Suggested fix |
|---|---|---|---|---|---|
| 1 | note | Inference 3: "The source codes the helmet's colours as a suffix, so the rule merges them" | Only two of the three helmet colours have a suffix. The third product number has none. The merge and the sum are correct. | A1, `HL-U509` row: `HL-U509, HL-U509-B, HL-U509-R`. Decision 7.13: "the black helmet is `HL-U509`". | "The source gives the helmet's three colours the same prefix and code (`HL-U509`, `HL-U509-B`, `HL-U509-R`), so the rule merges them" |

No `error` or `warning` found. The rules the author set for this section were checked and no breach was found.

---

Record (not part of the verifier's reports): the pass 2 note was applied as suggested after pass 2. No third pass was run.

---

findings-verifier, 2026-12-04, pass 3 (last): section Q7 of `analysis/findings.md` (whole section) against `analysis/output/07_composition.txt`, after the ten points of `07_findings_review.md` were applied.

Verified: C:\Users\renzo\Desktop\data-warehouse-project\analysis\findings.md section Q7 against C:\Users\renzo\Desktop\data-warehouse-project\analysis\output\07_composition.txt (cited Q2 and Q4 output sections also checked)
Checked: about 270 numbers, about 60 qualitative claims, 4 links

| # | Severity | Where | Problem | Evidence | Suggested fix |
|---|---|---|---|---|---|
| 1 | note | Inference 3, heading: "The helmet ranks first among the 2013 models by units only when its three colours are counted as one model" | Read literally, "only when its three colours" is too strong. Merging just the two largest colours would also put the helmet first. The comparison the section makes (all three merged against none merged) is correct. | C2, 2013 product grain: `HL-U509-R` 2,147 + `HL-U509-B` 2,031 = 4,178, above `WB-H098` (4,085). | "The helmet ranks first among the 2013 models by units when its three colours are counted as one model, but not when each colour is counted separately: an effect of how the source codes colours." |

No `error` or `warning` found. I checked the rules the author set for this section, including the word list, and found no breach. The approved figure in Inference 1 (1,249 + 1,204 = 2,453) is correct.

---

Record (not part of the verifier's reports): the pass 3 note was applied afterwards, at the author's request.
