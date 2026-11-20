# Pantry Plan trial build plan: first sprint

November 11, 2026. Companion to [PANTRY-PLAN-DESIGN-STUDY.md](PANTRY-PLAN-DESIGN-STUDY.md). As of November 12, all seven main sprint items are complete. The iPhone source passed type checking and the Mac logic suite ran 130 tests with one skipped and zero failures. Device and shopper verification is pending.

**Goal of the sprint:** one household can plan three dinners, shop one real trip, and come back a second week without the list quietly becoming wrong. Seven changes reach households. One more (H1) matters only if the owner runs the Kroger pilot.

**Guardrails for every item:** keep `Core` arithmetic and the product invariants in [CLAUDE.md](CLAUDE.md); stored data must still load; host logic tests only, no simulator; sample and shopper prices are never added together; an unpriced grocery is never $0.

Sample numbers are from the study's sample week: starter plan for two $18.22, after the swap $26.10, same dinners for four $33.98.

## Sprint 1

### T1. Three-dinner default, household shown on the list

**Built November 12.** A fresh iPhone setup plans three dinners for two. Existing saved settings keep their dinner count, and the list header uses the displayed plan's dinner count and household size. Host tests verified a fresh plan and a five-dinner backup. The Mac suite ran 130 tests with one skipped and zero failures, and the iOS source passed type checking. Device review is pending.

- **Shopper consequence.** The first screen matches what the trial asks for, and a wrong head count is visible before shopping.
- **Entry points.** `ios/PantryPlan/Core/Store.swift`:15 (`dinners: Int = 5`); `Views/ShopPantryViews.swift`:156-190 (list summary).
- **Before.** Fresh install shows "5 dinners for 2 people". The list never states the household.
- **After.** Fresh install shows "3 dinners for 2 people". The list shows "3 dinners · 2 people" under its title.
- **Depends on.** Any test asserting the default of five.
- **Accept when.** Fresh data plans three dinners in one tap; existing saved data keeps its own setting; the list line follows the current plan.

### T2. Honest wording for sample and part-priced totals

**Built November 12.** Demo estimates have a Sample estimate label. Partially priced groceries show the amount so far and the number priced. When the amount so far already exceeds the budget, the app still shows the minimum overage. The shelf-price editor explains the switch to entered prices before the first save. Existing price logic tests pass, and the iOS source passed type checking. Device review is pending.

- **Shopper consequence.** Pricing one grocery no longer looks like it broke the total. Covers **unknown prices**.
- **Entry points.** `Views/BasketViews.swift`:30-116 (`BudgetLines`); `Views/ShopPantryViews.swift`:156-190, 324-335 (`summary`, `total`); `Views/PricesView.swift`:184-402 (first save).
- **Before.** "$24.11 of $60.00 budget" (swapped plan, rice at home, eight groceries) with a small "Demo prices, fictional" link. After one saved price of $2.50: "Total incomplete", "$2.50 known · 7 items without a price".
- **After.** "Sample estimate" above the figure. Before the first save: "From now on this list adds up your prices. Groceries you haven't priced will say 'No price yet'." Then "$2.50 so far · 1 of 8 priced" and "Can't tell yet whether this fits $60.00."
- **Depends on.** Nothing in the model.
- **Accept when.** With one of eight priced, no screen shows a figure called a total; sample and shopper prices never appear in one sum; the existing unknown-price tests pass unchanged.

### T3. Optional pack size on the shelf-price form, and last week's pack offered again

**Built November 11**, after the owner approved it. Line numbers in this file were refreshed to the source as it is now.

- **What changed.** `ShoppingPackPrice` has an optional `packQty`, left out of stored data when absent. `packCoverage` and `packCoverageText` do the arithmetic and the sentence. `saveShoppingPackPrice` takes an optional size and unit, works out the pack count when it is left blank, and refuses a count that falls short. `pastPackPrice` offers a sized entry whatever the amount. The form has the new field with g, oz or lb, fills in the count as the size is typed, and stops following once the shopper types their own count. The grocery detail shows the size.
- **Checked.** Host logic tests: 118 run, 1 skipped (the gateway test), 0 failed, including four new ones for the arithmetic, the save rules, stored-data compatibility and the carried-forward price. All 29 app sources type-check against the iOS simulator SDK with no errors or warnings. No simulator was started and nothing was built for a device.
- **Not checked.** The form on a screen: layout, keyboard order, large text, VoiceOver. Whether a shopper will type a size.
- **Two differences from the wording below.** The offered price shows its size in the grocery's base unit ("$1.39 per pack of 454 g", not "16 oz"), because the typed unit is not stored. It names the saved week and its date, not the store, because list prices do not record a store.
- **Shopper consequence.** The app does the pack arithmetic and remembers the shelf. Covers **pack size changes**.
- **Entry points.** `Core/Store.swift`:20-28 (`ShoppingPackPrice`), 165-181 (`validatePackPrices`); `Core/ShoppingPresentation.swift`:135-158 (`packCoverage`, `packCoverageText`); `App/AppModel.swift`:619-638 (`pastPackPrice`), 640-708 (save, `packSize`, update); `Views/PricesView.swift`:184-402; unit conversion in `Core/Prices.swift`:7-49.
- **Before.** The form asks "Number of packs" and "Price per pack". No size, so the app cannot tell whether the packs cover the need. A saved price is offered again only when next week's amount is identical.
- **After.** A third, optional field: pack size with g, oz or lb. With a size, the form states the count: "One 16 oz bag is 1.6 oz short. 2 bags cover it." The last recorded size and price are offered next week whatever the amount, with date and store, and need one tap to accept.
- **Depends on.** A new optional stored field (`packQty`). Old data must decode with it absent. Check whether the web backup validator tolerates the extra field, or accept native-only as already done for AI recipes.
- **Accept when.** Need 500 g, size 16 oz, price 1.39: the form shows 2 packs and $2.78. With no size entered, behavior is exactly today's. A week later with a different amount, the form offers "$1.39 for 16 oz" and computes the count.

### T4. Keep valid checks, and say what changed

**Built November 12.** Fable saved the model and list changes and completed the host test run (126 executed, one skipped, zero failures). Codex type-checked all 29 app sources against the iOS Simulator SDK without booting a simulator. Device review of the notice and partial checkmarks is pending.

- **Shopper consequence.** A swap or pantry edit mid-trip no longer erases what is already in the cart. Covers **pack count changes** and **keeping valid shopping checks**.
- **Entry points.** `App/AppModel.swift`:479-498 (`swap`, `undo`), 271-285 (`setPantryText`), 609-614 and 688-708 (list prices); `Core/Store.swift`:149-154 (`checkKey`); `Core/ShoppingPresentation.swift`:113-129; `Views/BasketViews.swift`:261-366 (`ChecklistView`); `Views/ShopPantryViews.swift` list header for the notice.
- **Before.** A changed pack count gives a new check key, so the row is unchecked with no message. With a list price, any change in the amount needed drops the price and the check, even when the same pack would do.
- **After.** One reconcile step after any change to the basket. Same pack count: the check and price stay. Count went up: the row reads "1 of 2 in your cart". Grocery left the list while checked: it is listed under "In your cart, no longer needed". A notice names each change once. With a pack size from T3 the count is recomputed; without one, a smaller need keeps the entry and a larger need asks for the count again.
- **Depends on.** T3 for exact recomputation. The notice can live in memory for this sprint; it is lost if the app is closed.
- **Accept when.** Starter plan, check tortillas and one can of beans, swap dinner 3 to rice bowls: tortillas stay checked, beans read "1 of 2 in your cart", the notice names beans and chicken. Eggs priced at one pack, then the swap (10 eggs to 4): price and check remain. Undoing the swap restores the earlier state.

### T5. A stale plan keeps its dinners when only the head count changed

**Built November 12.** Dinners can update portions in place, using T4 to keep prices and cart progress where they still apply. Reuse has a people stepper that updates the preview and saves the selected household size only on apply. The Mac host suite ran 128 tests with one skipped and zero failures. All 29 app sources passed the iOS Simulator SDK type check. Device review is pending.

- **Shopper consequence.** Changing people no longer forces new dinners or a frozen list. Covers **stale plans**.
- **Entry points.** `App/AppModel.swift`:140-143 (`planIsStale`), 749-788 (`previewSavedPlan`, `useSavedPlan`); `Views/PlanView.swift`:195-199; `Views/ReuseSavedPlanView.swift`:53-69.
- **Before.** After a people change the only action is "Update plan", which picks new dinners, and the list takes no checks until then. The reuse review reads the household from settings and shows it as text.
- **After.** When only people changed: "Keep these dinners for 4" beside "Plan new dinners". The reuse review has its own people control; cancelling leaves settings alone.
- **Depends on.** T4, so checks survive the rescale by the same rule.
- **Accept when.** Two to four people with the swapped plan: "Keep these dinners for 4" gives the same three dinners at $33.98 sample. From the reuse review, changing people updates the preview, and Cancel changes nothing.

### T6. Pantry: "I have enough for this plan" and "Still have these?"

**Built November 12.** The shortcut fills the current plan's requirement. New and reused plans list the recorded pantry amounts they use and ask the shopper to confirm them. Marking an item used up recalculates the preview. Applying saves the plan and pantry choices together. Tests verified the $26.10 → $24.11 → $26.10 sample rice scenario and that a changed set of dinners prompts for any newly needed pantry items. The Mac suite ran 130 tests with one skipped and zero failures, and the iOS source passed type checking. Device review is pending.

- **Shopper consequence.** Rice at home takes one tap, and last week's rice cannot silently remove this week's.
- **Entry points.** `Views/ShopPantryViews.swift`:427-462 (pantry row); `Views/DinnerIngredientViews.swift`:164-257 (grocery detail); `Views/ReuseSavedPlanView.swift`:65-76; `App/AppModel.swift`:271-285 (`setPantryText`), 306-325 (`runPlanner`).
- **Before.** A gram field three levels down. The pantry never reduces. The reuse review says "1 item in your pantry today" without naming it.
- **After.** On the grocery and the pantry row: "I have enough for this plan", which fills the visible amount with what the plan needs. Before a new or reused plan is applied, each pantry item it relies on is listed with its amount, "Still have it" and "Used it up".
- **Depends on.** Nothing in storage; it writes the existing pantry amounts.
- **Accept when.** On the swapped plan for two, one tap on rice sets 300 g and the list drops from $26.10 to $24.11. With 300 g still recorded and the week reused for two, the review names "White rice, 300 g"; "Used it up" returns rice to the list (+$1.99, back to $26.10).

### T7. Correct the trial guide

**Done November 12.** The guide uses the current iPhone labels and covers pantry confirmation, sized prices, and receipt comparison for every dinner grocery. Labels were checked against the SwiftUI source.

- **Entry point.** [HOUSEHOLD-TRIAL.md](HOUSEHOLD-TRIAL.md):5-6.
- **Change.** Button names to "Plan dinners" and "Shopping list"; compare every dinner grocery's pack with the receipt, not three price lines.
- **Accept when.** Every label in the guide appears in the build being tested.

## H1. Only before an owner-run Kroger pilot

- **Shopper consequence.** One grocery with no match no longer blocks the whole basket. Covers **an unmatched item during store handoff**.
- **Entry points.** `Views/LocalStoresView.swift`:135-187 (review rows and the all-matched gate at 180), 281-310 (`submit`, count check at 284), 313-379 (picker); `Core/LocalStores.swift`:34-60 (`match`).
- **Before.** Every dinner grocery must be matched before sign-in. Sold-by-weight products never match. The need is shown in grams, picker rows show price per pack, and a stale review means choosing each product again.
- **After.** Each row can be set to "Keep on my checklist". The basket sends only matched groceries and lists the rest. The need is shown in ounces as well. Each option shows packs, total and what is left. One "Refresh prices" action.
- **Depends on.** Developer credentials, the local gateway and the simulator. Households cannot reach this screen: it is compiled only into debug builds (`LocalStoresView.swift`:20-26).
- **Accept when.** With rice unmatched and chicken sold by weight, the basket can still be sent with the other groceries, and the confirmation names what stays on the checklist.

## Order

T1, T2 and T7 are independent. T3 comes before T4. T4 comes before T5. T6 is independent.

## Where source verification ends

| Item | Verified by reading source | Still needs |
| --- | --- | --- |
| T1 | The default and where the summary is drawn | A device look at the list header at large text |
| T2 | Every string and the rule that produces it | Shoppers: do they read "so far" as not a total? |
| T3 | The form, the stored shape, the conversion code | A device in an aisle: will anyone type a size? Shoppers and a receipt |
| T4 | Check keys and where they are dropped | A device: notice placement, VoiceOver announcement. Shoppers: do they understand "1 of 2 in your cart"? |
| T5 | The stale rule and the reuse path | Shoppers: which button they choose |
| T6 | Pantry writes and the reuse summary | Shoppers and a receipt: did "enough" turn out to be enough? Cooking: was anything missing? |
| H1 | The gate, the match rule, the gateway calls | Live Kroger access, owner-run: real product names and sizes, whether chicken is sold by weight, what the cart shows |

Nothing in this plan needs a cooking trial to build. The cooking trial is what tells us whether the dinners are worth a second week.

## Later, not this sprint

- A swap sheet that shows each option's effect on the list.
- One remembered store for the picker, the price label and a per-store search link.
- "Couldn't find it", finishing a trip with open rows, and "Cook tonight".
- Reopen on the list mid-trip.
- Ounces and pounds beside grams.
- A close-call flag for near-miss packs (two trays of chicken for a 20 g gap).
- Device pass: large text, dark, VoiceOver.
- More dinners.
- AI per-dinner proposals; time words blocked in the draft validator.
