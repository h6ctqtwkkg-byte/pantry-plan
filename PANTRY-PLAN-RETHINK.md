# Pantry Plan product rethink

## Current direction from the owner · Sunday before the shop

On Sunday, the shopper chooses a dinner budget, how many people and dinners to cover, and a preferred store. Pantry Plan proposes meals whose missing ingredients fit that budget at that store. The main action adds the reviewed products and package counts to the shopper's retailer cart. The shopper completes checkout at the retailer or chooses **Use a shopping list instead** to shop in person.

The budget should influence which meals appear in the first place. For example, replacing chicken bowls with bean bowls only makes the trip cheaper if it changes the packages the shopper needs to buy. Explain a useful swap in those terms. An optional grocery photo or receipt can suggest what to check at home. Confirm what remains before removing it from the purchase. Show the dinner additions and the basis of the estimate, including which fees are excluded. An unpriced ingredient keeps the budget result open.

The first product test should follow a household from its Sunday budget to its actual cart, record any corrections and compare the quoted dinner additions with the retailer's subtotal for those additions. Record whether the household returns the following Sunday. Walmart is the owner's example in Bentonville. Direct cart access and usable local prices still need verification for each retailer. The current Figma flow illustrates the earlier list-to-comparison idea. The [Claude Opus prompt](PANTRY-PLAN-OPUS-PROMPT.md) carries the updated direction into the next design round.

## Earlier research and proposals

The November 16–17 research below records how the concept developed. The owner's Sunday budget and cart direction above supersedes earlier advice to remove the budget, lead with a list, or test demand for the whole app through dinner packs.

## November 17 expansion from groceries to dinners and local prices

The owner proposed taking a photo of last week's purchased groceries to inform the plan, plus finding low prices at nearby stores. This adds a useful starting point to the dinner-choice concept. The updated proposed promise is **“Show us your groceries. Get dinners that use what you have and a list of what to buy.”** Local price comparison can extend that promise once the actual stores and a suitable data source are verified.

### A short photo review

Support a current grocery photo, an older grocery photo, and a receipt or order screenshot. Each supplies different evidence.

| Input | What it can contribute | What the shopper confirms |
| --- | --- | --- |
| Current groceries or fridge photo | Candidate foods and legible package labels | Ambiguous items and which foods to use. A partial package may need a quantity check. |
| Last week's grocery photo | Candidate past purchases | Still have it, some left, or used it up. Last week's photograph cannot establish today's remaining stock. |
| Receipt or order screenshot | Item descriptions, purchase date, store, quantities, and prices where readable | Abbreviated names, discounts, line totals versus unit prices, and what remains today. |

The app should present a draft and let the shopper correct it. Start by confirming a few ingredients that would change the dinner suggestions. Recognition can leave an item unknown. Purchase history can inform candidate ingredients, while a separate preference choice establishes what the household wants to eat.

For example, a shopper confirms tortillas, eggs, and some cheese from the photo, and marks the chicken used up. Suggest meals from checked recipes that use the confirmed foods, then ask whether the remaining cheese covers the selected meals. Keep any uncertain amount visible on the shopping list until resolved. An approximate inventory can help select meals, while exact purchase subtraction requires a confirmed sufficient amount. Photo recognition performance remains untested in Pantry Plan.

This also gives the app a specific week-two interaction. Open the last scan, confirm what remains, then propose the next dinners. Confirmations should be quick enough that scanning saves effort over entering foods manually. Samsung Food already documents photo recognition followed by user selection of ingredients, so camera capture has an established competitor. [Samsung Food camera workflow](https://support.samsungfood.com/hc/en-us/articles/30025317487508-Getting-Started-with-Food-List)

### Compare the cost of the missing groceries

Start with the cost of buying the complete missing list at each of two or three selected stores. Show the store location, shopping method, when prices were checked, package counts, and any substitutions or offer conditions. Compare equivalent quantities and require shopper agreement for meaningful product changes. A lower unit price can still require a more expensive package for this trip.

Keep receipt prices labeled with their purchase date. They provide personal history. Current shelf, pickup, and delivery prices have their own sources and conditions. Include known fees in a checkout comparison, or clearly label a comparison limited to grocery subtotals. A store missing prices or products has an incomplete result and cannot be declared the cheapest complete basket. The supported claim is “Lowest total among the stores compared,” with coverage visible.

Default to one-store shopping. If splitting the list is offered later, show the extra trip and the estimated saving so the shopper can choose. For the initial experiment, record whether any price difference actually changes where people shop.

### What current access supports

- **Instacart has a concrete restriction.** Its standard Developer Platform terms, section 3.5(k)(iv), prohibit displaying priced items from multiple retailers on the same application screen. Section 3.5(l) also restricts comparing or transferring retailer baskets. Those terms make the standard platform an unsuitable assumed source for this comparison feature. A different agreement or data source would be needed. [Instacart developer terms](https://docs.instacart.com/developer_platform_api/guide/terms_and_policies/developer_terms)
- **Walmart describes localized pricing through its OPD program**, with access requests assessed for its private partnership network. Public documentation establishes a possible route, while Pantry Plan's access remains unestablished. [Walmart OPD introduction](https://walmart.io/docs/opd/taxonomy/grocery-introduction)
- **The existing Kroger pilot is an asset for investigating product lookup.** Permission to use its public API for cross-retailer comparisons remains unverified. The official acceptable-use page could not be read during this review, so third-party claims about its restrictions were not adopted as facts. [Kroger acceptable use](https://developer.kroger.com/documentation/public/getting-started/acceptable-use) · [Project pilot](KROGER-PILOT.md)

A direct retailer agreement or licensed data feed that covers the selected stores and permits comparison could supply the feature. Provider coverage, freshness, cost, and display rights are still open questions. Shopper-supplied receipts and shelf labels can support a limited observed-price experiment, with their dates and coverage retained. A collection of historical receipts alone would not establish today's cheapest store.

### Next experiment

Extend the five-household trial below with one real grocery photo or receipt per household. Measure corrections, time from upload to accepted meals, whether the confirmed foods actually cover the recipes, and whether scanning is easier than typing. A guided prototype can test this interaction before a production image service is built. Keep assisted recognition results identified so they do not imply automated accuracy.

The owner selected Bentonville, Arkansas, with Walmart and Harps plus other local grocery stores. Use the specific branches below as proposed defaults for the first comparison. The owner has selected the chains and city, but has not confirmed a usual branch or supplied a shopping basket.

The photo proposal makes interactive testing more important than the earlier pack-only demand test. A static menu can still test meal appeal, while the scan review and list changes need their own observed workflow. These are proposed additions. The codebase currently provides the grocery calculations but still needs image intake, recognition, review, and verified local price feeds.

### Bentonville pilot: one dinner plan, three stores

| Store | Proposed location | Role in the pilot |
| --- | --- | --- |
| Walmart Supercenter #100 | 406 S Walton Blvd, Bentonville, AR 72712 | First comparison store. The official page identifies the branch and grocery pickup/delivery. [Walmart location](https://www.walmart.com/store/100-bentonville-ar) |
| Harps | 1209 N Walton Blvd, Bentonville, AR 72712 | Second comparison store. Bentonville's tourism authority lists this location; Harps' own locator was inaccessible during the review. [Visit Bentonville listing](https://www.visitbentonville.com/listing/harps-food-store/78/) |
| ALDI | 1006 SW 14th St, Bentonville, AR 72712 | Proposed third store. Postmates lists this location; ALDI's matching locator URL opens but its address details did not render in the research tool. [Location listing](https://postmates.com/brand-city/bentonville-ar/aldi) · [ALDI locator](https://www.aldi.us/store/aldi/pages/locator/l/ar/bentonville/1006-sw-14th-street/f289) |
| Sam's Club #4969 — optional | 3500 SE Club Blvd, Bentonville, AR 72712 | Include for shoppers who confirm membership and accept bulk quantities. Compare the full package purchase cost. [Sam's Club location](https://www.samsclub.com/club/4969/grocery) |

The proposed experience is **photo or receipt → confirm what remains → accept three dinners → see missing groceries → choose a store**. Photo input stays optional so a household can get dinner suggestions immediately. The plan first makes use of confirmed food, then combines meals with overlapping ingredients, then compares the cost of the remaining purchases. Those are proposed selection rules, not measured savings claims.

Start with one household's actual basket before expanding the five-household trial. Confirm household size, meal exclusions, available ingredients, and acceptable product substitutions. Freeze the accepted dinners and required quantities so each store is being asked to supply the same plan. Allow ordinary household extras, but label whether the comparison includes them; a dinner-only list cannot establish the cheapest full weekly shop.

For the first experiment, use dated shelf-price observations collected during ordinary shopping where practical. Capture exact location, item and package size, price, offer conditions, and availability for every required purchase. Receipts can corroborate purchases on their recorded dates. Collect observations close together and show any date differences. This is a limited observed-price comparison, not an automated live quote. No complete basket or price winner has been established yet.

Harps' delivery help uses Instacart and says online prices and promotions can differ from in-store prices. Its specific local pricing policy was not readable. Keep shelf and online comparisons separate, and verify the permitted use of any online source before integrating it. No production price feed has been established for these stores. [Harps item-pricing help](https://delivery.harpsfood.com/help/section/1289447635/3657011174)

Show each store's full required package cost and coverage. An incomplete basket gets an unresolved-items count and no cheapest badge. A complete comparison can identify the lowest observed grocery subtotal among the included stores, with its dates and exclusions visible. Record whether the result changes store choice and whether the difference is worth the shopper's travel. If reliable coverage or useful savings cannot be demonstrated, continue testing the photo-to-dinners experience while leaving price comparison experimental.

## Recommended direction

Build toward a product that chooses three dinners a household will actually cook and turns them into one dependable shopping list. Test the meal offer through two real shopping weeks before committing to the app remake. The owner clarified that people who expressed interest most wanted someone to tell them what to cook and make the shopping list. That is the strongest direct guidance for this decision.

**Proposed promise — “Three dinners chosen for you, with one list for your usual grocery shop.”**

Start with a two-adult household where one person handles the main weekly shop, wants to cook about three ordinary weeknight dinners, and gets stuck deciding what to make. The first version should offer familiar meals using readily recognizable ingredients. This audience is a test hypothesis. The owner has established interest in the task, but the household size and willingness to pay remain unmeasured.

The product earns a return visit when a household wants another suitable week and the previous one went well. Over time, it can remember which meals they liked, which they rejected, and which they never cooked. The largest risk is that the household dislikes the proposed meals. Rejecting two of three dinners can put the planning work back on the shopper before the list has any value.

## What the current evidence changes

The current planner is capable of calculating ingredients and package quantities. It selects from seven sample recipes using variety, price, and missing-price rules. Identical inputs produce identical results. It has no ranking based on meals cooked recently, taste feedback, or whether a household wants to make something again. All seven sample meals now have cooking guides, although their quantities remain labeled unvalidated. Earlier records that mention only three guides are stale. [Sample catalog](ios/PantryPlan/Core/SampleData.swift) · [Planner](ios/PantryPlan/Core/Planner.swift) · [Cooking guides](ios/PantryPlan/Views/StarterCookingGuide.swift)

Two hidden burdens weaken the old budget-and-pantry proposition. Shelf prices entered for the current trip live separately from the reusable price book used by the automatic planner. Completing this week's pricing therefore does not automatically teach next week's planner those prices. Pantry quantities also need confirmation and correction because shopping checks and cooking do not update inventory. These findings support a quick check of the ingredients needed for this trip, with prices optional. [App model](ios/PantryPlan/App/AppModel.swift) · [Stored data](ios/PantryPlan/Core/Store.swift)

The prepared dinner pack supplies six meals and two shopping lists, but its quantities and package assumptions differ from the app's sample catalog. Select and check one version of the recipes for the trial. Combining the two versions would create avoidable inconsistencies. Kitchen checks, household use, and sales are still pending in the records. [Pack content](launch/starter-pack/menu.json) · [Launch record](launch/starter-pack/LAUNCH.md)

## The alternatives a household already has

The baseline is the household's actual routine. They may remember a few dinners, copy a saved grocery list, browse recipes, or use a retailer's previous purchases. That has little setup cost. Pantry Plan has to remove enough deciding and list-making to earn another step in their week. The pilot should capture the last real list and how it was made before showing the proposed product.

| Alternative | Current primary-source evidence | Consequence for Pantry Plan |
| --- | --- | --- |
| AnyList | Personal recipes, meal calendars, recipe scaling, grocery lists, and entered-price totals. Its website lists Complete at $9.99/year for an individual and $14.99/year for a household. | A combined list and a budget field provide little differentiation. [AnyList Complete](https://www.anylist.com/complete) |
| Sidekick | Recipe packs deliberately share fresh ingredients and use a recurring set of pantry staples. | Coordinating ingredients across three dinners already has a direct competitor. [Sidekick's approach](https://help.sortedfood.com/hc/en-gb/articles/4639306568978-How-does-Sidekick-help-me-reduce-food-waste) |
| Meals Hub | Mealime's official notice gives October 21, 2026 as its discontinuation date and directs people to free Meals Hub in Albertsons apps and websites. The notice says meal plans and shopping lists can also be used by people who shop elsewhere. | Older comparisons with a standalone Mealime app need updating. Free meal suggestions and lists are a serious substitute. [Mealime transition](https://www.mealime.com/closing) |
| Plan to Eat | Its site offers personal recipe collections, reusable menus, a meal calendar, and automatic lists, with web subscriptions listed at $5.95/month or $49/year. | Organizing a household's own meals is also an established category. [Plan to Eat](https://www.plantoeat.com/pricing/) |

Other apparent gaps have competition as well. AnyList describes an Ideas tab and reusable templates in its meal-planning beta. Samsung Food documents ingredient-based recipe search and a paid option that prioritizes ingredients from a food inventory. Public product descriptions establish advertised capabilities. They do not establish how easy or satisfying those apps are in use. [AnyList beta](https://help.anylist.com/articles/meal-plan-beta-test/) · [Samsung Food ingredient search](https://support.samsungfood.com/hc/en-us/articles/30251599415956-How-to-Search-for-Recipes-Using-Your-Available-Ingredients)

The proposed advantage is a particularly easy, reliable weekly experience for this small audience. That is an execution hypothesis, with no demonstrated competitive advantage yet. A bigger recipe count, an AI button, or a different color scheme would not establish that advantage on its own.

## Three directions worth comparing

| Decision | A. Three dinners chosen for you | B. Plan from your familiar dinners | C. Ready-made dinner packs |
| --- | --- | --- | --- |
| Starting point | The household wants help deciding what to cook. | The household already has a repertoire and wants help organizing it. | The household wants to buy a prepared menu and list. |
| Repeat value | Another suitable week, remembering preferences and unfinished meals. | Reuse favorites and adjust quantities and the list. | Purchase another menu when the previous meals worked. |
| User effort | Set people, reject unsuitable meals, check relevant groceries at home. | Enter or import recipes, then choose meals and check groceries. | Read a preview and check off what is already at home. Edits are manual. |
| Trust requirement | Appealing, kitchen-checked recipes and correct updates after a swap. | Faithful recipe capture and quantity conversions. | Accurate recipes, portions, and printable lists. |
| Distribution | A complete sample week can demonstrate the experience through a self-serve link. Finding buyers remains untested. | Show the improvement to people already maintaining meal rotations. Setup friction can hurt conversion. | A clear preview and download offer are relatively easy to distribute. Content demand still needs proof. |
| Payment hypothesis | Pay for another suitable week and convenient adjustments. | Pay for recurring organization and saved effort, against inexpensive established tools. | Pay once for useful content. This can support a small content business. |
| Dependencies | Curated recipes and modest preference logic. Core value can work without retailer APIs or hosted AI. | A personal recipe catalog and reliable normalization, beyond today's fixed catalog. | Checked content and download delivery. |
| Main failure | Too many meals rejected, or people choose a free substitute. | Setup and maintenance exceed the effort of their existing list. | People buy once, or never cook the meals. |

Choose A as the intended product. Use C as its first delivery experiment. B is the strongest alternative if trial households repeatedly ask to substitute their own usual dinners. The owner's clarification favors A because people asked for help choosing the meals. The pilot must still demonstrate that the supplied choices are useful.

## The smallest useful experience

Consider Jamie, who shops for two adults and wants three dinners this week. This is an illustrative household, not an observed participant.

1. **See three meals.** After confirming the household size and any meal exclusions, Jamie sees chicken and black bean rice bowls, bean and cheddar quesadillas, and egg fried rice. Each opens the ingredients and usable cooking instructions. A swap offers a small number of suitable replacements. If the available menu cannot fit the household's needs, the product says so.
2. **Accept the week.** Keep all three or replace a dinner. One accepted plan produces the grocery list. The app version would show what a swap adds and removes before applying it. The initial pack trial offers only the specific alternatives its prepared lists support.
3. **Check home.** Review only ingredients these dinners require. Mark “Have enough,” “Need to buy,” or enter a partial amount when useful. An uncertain amount stays on the list for checking. The trial should measure whether this takes less effort than the household's usual check.
4. **Shop.** Show the amount needed, the assumed package size when known, and an aisle-grouped checklist that also accepts household extras. For example, the pack's two rice dinners require 300 g dry rice together. If Jamie confirms 100 g at home, 200 g remains to buy. A 454 g bag covers it. That arithmetic depends on the confirmed stock and actual label. Unknown pack sizes show the required amount until checked. These numbers illustrate the existing pack data, whose meal portions still need kitchen testing.
5. **Handle reality.** Missing shelf price means the household can still shop without a cost estimate. An optional running subtotal identifies unpriced items. If an ingredient is unavailable, keep it unresolved and show the meals affected. Offer only a supported replacement or a dinner swap. In the pilot, record any manual correction needed. After groceries have been picked up, a swap must identify food already in the cart that is no longer needed.
6. **Cook and return.** Jamie can open any planned dinner without assigning rigid weekdays. Record a simple “Made it” and “Make again?” The following week can offer one liked meal and suitable different ones. An uncooked dinner is offered for carryover only after Jamie confirms the ingredients still available. Ingredient availability and food condition need the shopper's judgment.

For an iPhone version, use three ordinary destinations for this week, the shopping list, and saved meals/settings. The week's three dinners lead. Its main action makes or opens the list. Cooking lives with each dinner. The interface should reveal only the next useful decision, with source and uncertainty stated wherever a price or quantity affects it.

## What a remake would actually involve

Reuse ingredient aggregation, household scaling, pantry subtraction, shopping checks, extras, saved snapshots, backup handling, and package calculations where package sizes are known. These are the current project's strongest technical assets. The app can do that work locally. [Engine](ios/PantryPlan/Core/Engine.swift) · [Shopping presentation](ios/PantryPlan/Core/ShoppingPresentation.swift)

The first product version needs a small kitchen-checked recipe collection, meal acceptance and rejection, a simple record of what was cooked and liked, and a tested way to replace one meal while updating the list. Begin with a few curated three-dinner menus and explicit replacements. This avoids requiring a large recipe database or arbitrary recipe import before learning whether people accept the food. Measure preparation time and portion feedback before making claims about them.

Remove the required budget input and fictional totals from the proposed consumer entry flow. Keep entered prices as an optional shopping tool. Move exact pantry accounting behind the relevant grocery. Leave AI configuration, retailer carts, order history, and complex price-source management out of the first offer. Each can be reconsidered when an observed need justifies its cost. The name Pantry Plan can carry forward even though maintaining inventory is optional.

AI could eventually interpret a request such as “change the bean dinner,” but the first menus and replacements can be selected from approved recipes. Models do not supply authoritative prices or quantities. Current native AI depends on a localhost gateway, and Kroger cart access is a developer pilot. A reliable real-dollar budget proposition would need a separately verified price-data strategy. [AI transport](ios/PantryPlan/Core/AIGateway.swift) · [Kroger pilot](KROGER-PILOT.md)

Use a phone-readable pack for the first demand test. If households repeatedly want swaps, changing portions, and carryover, the native iPhone app already provides a useful foundation for that next experiment. Installation must work without the owner's Mac for a wider iPhone pilot. If downloads satisfy the need and buyers return, continuing as a pack product is a valid outcome.

## A two-week test with a purchase decision

Recruit five households matching the proposed behavior from the people who already expressed interest. Count everyone invited and everyone who declines. These contacts provide a convenience sample, so results would justify another small experiment rather than a market-size or revenue forecast.

Use a single, phone-readable menu-and-list format for all five. Week one is free. Prepare separate downloads for each week because the current PDF contains both weeks. State from the start that a second three-dinner week will cost **$5 as a one-time pilot purchase**, with the meal titles visible before purchase and its complete recipes and list delivered on purchase. This is an experimental price, chosen to test another week's value with a small commitment. The older $9 two-week pack is another untested price. A pack purchase measures demand for the meals and list. Recurring software pricing remains an open question.

| Timing | Work and observation |
| --- | --- |
| Days 1–2 | Ask each household how it planned its last ordinary shop and what it cooked. Choose the exact trial recipes, reconcile their lists, and check portions and instructions in the kitchen as part of ordinary meals where possible. Prepare the week-two offer and delivery before inviting a purchase. Existing storefront setup is pending. Track added spending and all preparation/support time. |
| Days 3–7 | Give the first three-dinner menu and list. Observe whether people accept the meals without individual coaching. Time the first decision, record swaps and reasons, and record whether they shop from the list and cook at least two meals. Use the existing worksheet for missing ingredients and pack mismatches. |
| At the next planning moment | Keep the second week's preview and $5 offer available at the same known link. Record who returns before a personal reminder. If a neutral reminder is needed, record it separately. Count completed, unrefunded purchases and successful delivery. |
| Days 8–14 | Observe the second shop and meals actually cooked. Record whether users requested a swap, portion change, or carryover and what work that required. Ask what they would use for the following week and why. If a household's ordinary trip falls later, mark its result pending. |

Use these proposed decision rules. They are operating choices for a small pilot, not statistically validated thresholds.

- **Continue with a small app prototype** if at least three of five households shop from week one's list and cook at least two dinners, at least two of those same households purchase week two, shop from its list, and cook at least two of its dinners, and at least two encounter a recurring adjustment that interactive list updates would materially help. Correct recurring quantity errors before expanding. Record whether repeat users needed coaching.
- **Continue with packs** if repeat purchases and cooking occur but most people are satisfied with a static menu and list. More software would add little demonstrated value at that point.
- **Revise the menus** if at least three households reject two or more proposed dinners, or repeatedly need unsupported substitutions. Capture whether taste, effort, portions, ingredients, or schedule caused rejection. Successful arithmetic cannot compensate for unsuitable food.
- **Reconsider the business** if people complete week one but no one buys week two. Ask whether the cause was price, food, timing, or a preferable substitute. One purchase is ambiguous and calls for another small test. Interest, downloads, and compliments alone are insufficient.

The first-visit design target is choosing an acceptable three-dinner plan within three minutes, with at most one swap and no coaching. Measure it as a usability target rather than a claim. Track support minutes per household and recipe preparation work separately. A product sold self-serve still needs an affordable way to attract buyers and maintain reliable content. A later test through one relevant public audience should measure actual visits and purchases before any paid acquisition plan.

**Following the November 17 additions, the next evidence needed is one real grocery photo or receipt, confirmed remaining food, and an accepted three-dinner plan for the Bentonville comparison.** Once the recipes and list are checked, invite five interested households to try the weekly experience. The invitation should show the meals and explain any free week and optional paid follow-up. The existing trial worksheet can capture the shopping evidence. [Household trial worksheet](HOUSEHOLD-TRIAL.md)

## Decision limits and workspace status

This recommendation uses the owner's clarification, source behavior, and advertised competitor capabilities. Household-size choice, meal appeal, repeat use, conversion, and acquisition costs remain hypotheses. Actual household observation could favor personal meal rotations, a reliable budget product, a pack business, or stopping.

The earlier `PlanView.swift` remake draft remains partial and unverified. It changed the ordering of meals and budget and the shopping action before this strategic task began. Treat that draft as work in progress when the next build starts. The wider app still needs the recipe and behavior evidence described above before being presented as a validated product.
