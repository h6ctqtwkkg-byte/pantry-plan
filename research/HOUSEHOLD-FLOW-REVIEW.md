# Pantry Plan household flow review

This review covers the native flow from planning dinners to shopping and cooking. It compares documented competitor flows with the app’s Swift code and uses the household trial worksheet as the test scenario.

## What other apps do

| Product | Observed behavior | Implication for Pantry Plan |
| --- | --- | --- |
| Mealime | Groups groceries by aisle, lets shoppers hide completed items, and offers ingredient details about how much to buy and where it is used. | Keep needed quantities visible while entering prices. Give shoppers an optional view of what remains. [Grocery list guide](https://support.mealime.com/article/151-getting-started-guide) · [Completed items](https://support.mealime.com/article/94-how-to-show-completed-grocery-list-items) |
| AnyList | Combines similar recipe ingredients while retaining the recipe links. Favorites help shoppers add repeat purchases. | Preserve Pantry Plan’s existing recipe traceability. Repeated purchases are a good candidate for reducing price entry later. [Recipe ingredients](https://help.anylist.com/articles/add-recipe-ingredients-to-list/) · [Weekly shopping](https://help.anylist.com/articles/weekly-shopping/) |
| Plan to Eat | Updates shopping quantities when servings change, and supports adding items that are outside the meal plan. | Invalidate an old pack estimate when the amount needed changes. Let a future extra grocery list share the same trip while keeping the dinner budget clear. [Serving changes](https://learn.plantoeat.com/help/change-the-serving-size-of-recipes-already-placed-on-your-planner-app) · [Shopping list](https://learn.plantoeat.com/help/create-a-shopping-list-app) |

## Fixed in this pass

- **Amounts disappeared after the first price.** Shop and the shared list now retain the needed quantity for each unpriced item. The two-field price editor also shows how much the recipes still need.
- **Budget results disagreed across screens.** Plan, Shop and Basket now use the entered list prices when available. The same calculation marks an estimate incomplete while prices are missing and warns when the known amount alone exceeds the budget.
- **Editing or saving could lose pickup status.** A price edit preserves a check when the pack count stays the same. A changed count needs a new check. Saved weeks capture applicable manual pack prices and display the matching checklist after reopening. Reusing a saved plan prices a fresh trip.
- **A stale list could still be checked off.** Shop now sends shoppers to Plan or Pantry to repair the list first. Plan also discloses when replacing a week clears its shopping list prices.
- **Finished items took up space during the trip.** Shop can now hide picked-up items. Shoppers can show them again, and sharing still includes the full list.
- **Unreadable storage could become a fresh trip.** The app now blocks edits while saved data is unavailable and offers a retry. Corrupt-file recovery proceeds only after preserving the original bytes.
- **A failed restore could report success.** Backup restore and saved-plan reuse now persist successfully before replacing the current trip.

## Ideas to validate on the first trip

1. **Add a grocery.** Shop now accepts extras with an optional price per pack. They appear on the same checklist and shared list, with a separate subtotal. During the trial, see whether shoppers can leave their second list behind.
2. **Confirm a previous pack price.** The price editor can offer a rate from a saved week when the grocery and required amount match. It shows the saved week and date and asks shoppers to check the pack size and shelf price. The action fills in only the price field.
3. **Check cooking essentials before leaving.** The **Before you shop** disclosure shows the planned dinners’ existing notes about items like cooking oil and water. It appears even when the pantry covers the dinner groceries.

Use the first grocery trip to see which of these saves effort. The worksheet records the first place a shopper had to guess, three matching receipt lines, and whether they came back the next week. [Household trial worksheet](../HOUSEHOLD-TRIAL.md)

## Verification

Before the storage changes, all 102 Mac Swift tests passed, including a gateway test with a local stub. The prior physical iPhone build passed signature and bundled privacy manifest checks.

The storage changes passed an isolated Mac check against the production storage code for missing files, read failures, failed corruption preservation, retry, and valid reload. Regression tests were added for startup protection and failed restores, and existing reopen coverage now includes manual prices, checks, extras, and a saved week. The full suite and updated iPhone build remain unverified because automatic permission review timed out twice and the sandboxed attempts could not complete. The physical iPhone screen check and kitchen trial are pending.
