conclusions-reviewer, 2026-12-04, review of section Q7 of `analysis/findings.md` (after the two findings-verifier passes and the pass 2 note).

Reviewed: section Q7 of `C:\Users\renzo\Desktop\data-warehouse-project\analysis\findings.md`, in full.

Checked against:
- `analysis/output/07_composition.txt`
- `analysis/07_composition.sql`
- `analysis/07_plan.md`
- decision 7 (7.1-7.13)
- Q2 and Q4 of the findings
- `analysis/questions.md`
- both verifier passes

**Verdict: sound with reservations.** The observations are careful, and I found no banned words and no popularity, profitability or demand claims. The main problem is Inference 1. Its "at every grain" holds only for the cut and the colour coding that were used. The section also leaves the "which products" part of its question mostly unanswered.

| # | Required / optional | Severity | Where | Problem | Suggested change |
|---|---|---|---|---|---|
| 1 | Required | High | Inference 1 ("at every grain"; "no model in common"); observation 6 ("No Bike is in the list of ... models") | **The model-grain result comes from the same uneven colour coding that Inference 3 describes for the helmet.** `BK-M68B` and `BK-M68S` are "Mountain-200 Black" and "Mountain-200 Silver" (A1). Their 2013 units add to 1,249 + 1,204 = 2,453 (C1), above the 10th model by units (`LJ-0192`, 1,652). With bike colours merged, as helmet colours are, the largest model by revenue would also be in the units list. The section warns about the coding where it raises the helmet, but not where it keeps a Bike out. | Remove "at every grain" and limit the model claim to the rule. Full text is below the table. |
| 2 | Required | Medium | Inference 1 and the 2013 table in observation 2 ("three largest") | **The cut of three is not in the plan, and the result changes at four.** Road Bikes are 4th by units (7.72%) and Tires and Tubes are 4th by revenue (1.42%). With four subcategories, the two lists share two items. I cannot tell whether the cut was chosen after seeing the output, but it reads that way. | State the 4th places, as in the text below the table, or drop the subcategory sentence from the inference and keep only the table. |
| 3 | Required | Medium | Observations 3-5, against the question | **The question asks which products hold the largest shares in each year, but the section gives almost no product shares.** No 2011 product share appears. For 2012 only the name `BK-M68B-46` is given. For 2013 the largest product by revenue is not named. The reader has to open the output. | Add one sentence or a small table, all from C1 and C2. 2011: `BK-R93R-48` (16.94% of revenue, 15.12% of units). 2012: `BK-M68B-46` (7.25%, 6.06%). 2013: `BK-M68B-42` by revenue (5.94%) and `WB-H098` by units (7.73%). |
| 4 | Required | Medium | Hypotheses, only item (`BK-R89R-58`) | **It singles out a difference in revenue per unit, which the section says it does not read as a price.** It does not bear on the question, and "how the source recorded that product" is too vague to test. If it means the product belongs with `BK-R89B`, the 2012 order of the two largest models would reverse (observation 4), and the section does not say so. Price changes within the year are another possible reason. | Delete it and write: "None. The section is descriptive." |
| 5 | Optional | Medium | Observation 7 and Inference 4, 2012 model rows (99.7%, 96.9%) | **The 2012 model list is close to the 2011 case that is "not read".** Seven models have 12 months of sales and ranks 8-10 have December only. Those seven models have 31 products, which equals 80 active products minus the 49 first sold in December (Q2 G4). So N = 40 appears to consist mostly of one-month models, and k / N = 25.0% is a weak reference. The output does not print months for models outside the lists, so this is my inference. | Add to observation 7: "In 2012 the ten models are the seven with 12 months of sales and three with sales only in December, so these shares are not read beyond the effect of the grain." Use the 2013 figures as the example in Inference 4. |
| 6 | Optional | Low | Inference 4, the reason given | The conclusion is right, but k / N is not the full reason. The share cannot fall when products are grouped, because the models of the ten largest products contain those products and their other variants. | "The models of the ten largest products contain those products and any others of the same code, so the ten largest models cannot hold a smaller share." Keep N and k / N after it. |
| 7 | Optional | Low | Inference 2 | "Mostly" and "a few" have no threshold. In 2013 two of the five models contribute one product each. "Three in 2011, four in 2012 and five in 2013" can be read as a trend, which the section rules out. The last sentence mentions sizes but not that colours count as separate models. | Heading: "The ten largest products by revenue belong to three to five models, depending on the year" breaks the "depend" rule, so use: "In each year, several of the ten largest products by revenue are sizes of the same model." End with: "The rule counts the sizes of a bike as one model and its colours as separate models. The counts are not compared across years." |
| 8 | Optional | Low | Inference 1, last sentence (2011 and 2012 lists) | It sits under a 2013 heading and invites a cross-year contrast. The lists coincide in 2011 and 2012 when both hold only Bikes. | Delete it (observation 3 already covers 2011), or add "both lists hold only Bikes in those years". |
| 9 | Optional | Low | Inference 3, heading ("not of the products") | This is the author's wording, so it is the author's call. It still overstates slightly: first place needs both the merge and the units the three helmets sold. The first half of the heading already says this exactly. | Keep "only when its three colours are counted as one model" and end with "an effect of how the source codes colours". |
| 10 | Optional | Low | Observation 2, 2012 | The small shares of the other 12 subcategories are given without time on sale, which section B does not print. Eleven of them are Accessories or Clothing, which first appear in December 2012. | Add: "Eleven of these 12 are Accessories or Clothing, first sold in December 2012 (Q2 observation 3)." |

**Suggested text for Inference 1 (covers 1, 2 and 8):**

> **In 2013 the ten largest products by units and the ten largest by revenue have none in common.** The first are Accessories and Clothing and the second are Bikes (observations 5 and 6). By category, Accessories have the largest share of units and Bikes the largest share of revenue (observation 1). The three largest subcategories also differ, but Road Bikes are fourth by units and Tires and Tubes fourth by revenue (section B). The ten largest models have none in common under the rule of decision 7.13, which keeps bike colours apart. This would not hold if colours were merged: `BK-M68B` and `BK-M68S` together have 1,249 + 1,204 = 2,453 units, above the tenth model (1,652).

The last sentence gives a figure for the colour-merged grain. The plan (section 8) says the caveats mention that grain without a figure, so the author should decide. Without the figure, end the paragraph at "which keeps bike colours apart, and is not read beyond that rule."

**What holds up:**
- The product-grain result for 2013 is solid. The largest unit count in the revenue list is 423, against 1,953 for the 10th product by units.
- The rules on the 2011 model lists, the one-month ranks and the use of N and k / N are followed.
- Decision 7.13 is applied as written.

**Questions the author should be able to answer before accepting the section:**
1. Is it acceptable to state that no Bike model is among the largest by units, given that this changes when bike colours are treated like helmet colours?
2. Why three subcategories and not four?
3. Can a reader name the largest products of each year, with their shares, from the section alone?
