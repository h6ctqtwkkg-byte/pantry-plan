# Pantry Plan design study

November 11, 2026. Product and usability study of the native iPhone app, written in the Pantry Plan Claude Code session from [PANTRY-PLAN-FABLE-BRIEF.md](PANTRY-PLAN-FABLE-BRIEF.md).

This was a research, design and prototype pass. No app code, stored data, Figma file or capture was changed. No simulator, gateway, build, test run, sign-in, registration or order was started.

**Update, later on November 11.** After reading this study the owner approved sprint item T3 and it was built: the shelf-price form now takes an optional pack size, works out the pack count, and offers last week's sized price again whatever the amount ([PANTRY-PLAN-TRIAL-BUILD-PLAN.md](PANTRY-PLAN-TRIAL-BUILD-PLAN.md), T3). It was checked with one host test run and one type check; still no simulator, gateway or device build. Everything below describes the app **as it was studied**. Where it says the price form has no pack size, or that a price is offered again only for an identical amount, read "before T3". The "Total incomplete" wording is unchanged. Line numbers for the four files T3 touched were refreshed to the current source.

## Recommendation

**Run the household trial on the shopping list, and fix the three places where the list stops being trustworthy.** The app's distinctive work (combine dinners, subtract what's at home, round up to whole packs) is correct in source and shows up on the list. The budget figure does not yet carry weight: every dollar a new shopper sees is a made-up sample price, and at those prices the $60 budget never binds for three dinners ($18.22 to $26.10 in the sample week; even seven dinners for four comes to $42.50).

| # | Design decision | What supports it | Strongest reason it might be wrong |
| --- | --- | --- | --- |
| 1 | **Plan first.** Open on an editable three-dinner plan, lead straight to the list, and label the dollar figure "Sample estimate" until the shopper has shelf prices. | The first useful screen today is five taps away for the three-dinner scenario and the first number is fictional (§3, §5). With seven recipes, questions asked up front cannot change the plan much. | The people who told the owner the idea was useful were reacting to a *budget* planner ([HANDOFF.md](HANDOFF.md):7). If the dollar verdict is what brings people in, a list-first app competes with list apps that already combine recipe ingredients. |
| 2 | **One price record per grocery: pack size, shelf price, date, store.** Enter it once in the aisle, offer it again next week, never add it to sample dollars, and show a part-priced list as progress. | Saving one pack price today turns the whole total into "Total incomplete"; the form has no pack size, so the app cannot tell whether the packs cover the need, and the price is not offered again unless next week's amount is identical (§4 rows 1, 6). | Typing a size and a price in an aisle may be more than households will do at all. If nobody enters prices, only retailer prices (Kroger first) make the budget real, and this work only improves an interim path. |
| 3 | **Pantry as a "have it" check on the list, confirmed again before each new week.** Keep exact amounts as the optional detail. | Pantry entry is three levels down and in grams; the pantry never reduces, so last week's rice silently removes rice from this week's list (§3 journey 2, §4 rows 2, 3). | A per-plan "have enough" is a guess. It gives up the exact stock that makes "subtract the pantry once" reliable across weeks and could cause the under-buying it is meant to prevent. |

Store handoff comes fourth on purpose: in the build a household can install, every store is a link out plus the checklist (§8). The Kroger basket review is worth designing now and worth building only when the owner can run it.

## How to read the evidence

| Label | Meaning |
| --- | --- |
| **[S]** | Behavior verified by reading current source. Cited as `file:line`. |
| **[C]** | Seen in a saved capture from `captures/2026-11-10/` (light appearance, default text size, 1170×2532). |
| **[D]** | Stated in a project record. Records describe earlier versions unless they match [S]. |
| **[M]** | My arithmetic, re-deriving the engine rules in a scratch script. Cross-checked below. |
| **[W]** | My walkthrough judgment about what a shopper would probably do. Not an observation. |
| **[P]** | A design proposal or hypothesis. Every target number is proposed until measured. |
| **[X]** | An external source, with the date I read it or the party that verified it. |

There are **no observations from real shoppers, physical devices, kitchens or live retailers** in this report. The repo has none either: [HOUSEHOLD-TRIAL.md](HOUSEHOLD-TRIAL.md) is an unfilled worksheet and the only shopper signal is the owner's report of informal interest ([HANDOFF.md](HANDOFF.md):7).

**What I inspected.** All SwiftUI views for the dinner plan, list and pantry, dinner detail, local stores, prices, extras, saved weeks, AI and More; `App/AppModel.swift` and `App/PantryPlanApp.swift`; Core files `Engine`, `Meals`, `Planner`, `Prices`, `ShoppingPresentation`, `LocalStores`, `Store`, `MealDraft`, `SampleData`; `gateway/kroger.js` and `gateway/prompt.js`. Read in part: `Theme.swift`, `StoreQuotes.swift`. Not read: tests, `OrderHistory*`, `AIGateway.swift`, `FruitMarks.swift`. Captures viewed: `overview.jpg`, `01`, `02`, `03`, `08`, `09`, `11`, `13`, `15`, `17`, `23`, `28` (11 of 28).

**Figma: not inspected.** The Figma connector is signed in with a View seat and refused both a session and a read on file `5uk9aO3MvXRHTuHz7YQ3a3` ("you don't have edit access to this file"). The browser pane opened the file's tab but could not return a screenshot or page text. So I did not compare the captures with the editable page, did not see the Kroger basket frame the owner liked, and did not add a study page. §11 gives the frame blueprint instead; the clickable version and the full frame map are companion files from the same session (`research/pantry-plan-usability-prototype.html`, `research/pantry-plan-figma-frame-map.md`).

## 1. Baseline

### The sample week used throughout

One scenario, computed from the engine rules and the sample catalog (`Core/SampleData.swift`:21-55, `Core/Meals.swift`:25-43, `Core/Engine.swift`:321-375, `Core/Planner.swift`:45-124) [M].

| Step | Dinners | Dinner groceries | Sample total |
| --- | --- | ---: | ---: |
| Week 1, two people, three dinners, $60. Planner's own pick | Egg fried rice with vegetables · Black bean & cheese quesadillas · Egg & salsa breakfast wraps | 8 | $18.22 |
| Swap dinner 3 for Chicken & black bean rice bowls | fried rice · quesadillas · chicken bowls | 9 | $26.10 |
| Rice already at home (300 g entered) | same | 8 | $24.11 |
| Add "Paper towels", no price | same | 8 + 1 extra | $24.11, extras not priced |
| Week 2, same dinners for four, 100 g of rice left | same | 9 | $33.98 |

The swap adds one tray of chicken ($6.99) and a second can of black beans ($0.89): +$7.88. Going from two people to four adds the same two things, by coincidence: a second tray of chicken and a third can.

Week 2 is where the brief's rice case comes from. Two rice dinners for four need 600 g; with 100 g at home the shopper buys **500 g**. No three-dinner plan for two reaches 500 g (the most is 450 g), so the store-handoff design in §8 uses week 2.

**Cross-checks.** The same script reproduces three numbers recorded from the simulator on November 5 ($18.22, $16.23 with 150 g of rice, $24.48 for four; [BUILD-006.md](BUILD-006.md):22-24) [D] and the two totals visible in the November 10 captures, which show a different swap (lentil soup): $22.49 (`02-dinners-plan.png`, `08-shopping-list.png`) and $24.48 for four (`23-reuse-plan.png`) [C]. It is still my re-derivation, not a run of the Swift code.

Three things the numbers show before any design:

- **One person pays what two pay.** The planner picks the same three dinners for one person and the total is the same $18.22 [M]. Whole packs absorb the difference.
- **Repeating a dinner can cost nothing.** Swapping dinner 3 for a second night of fried rice or quesadillas changes the total by $0.00 [M]. The packs are already on the list.
- **Strict rounding has absurd edges.** Rice bowls for four need 700 g of chicken; the sample tray is 680 g; the list buys two trays ($13.98) for a 20 g gap [M]. Lentil soup three times for two needs 456 g of lentils against a 454 g bag.

### Records versus current source

| Record says | Current source or capture | Use |
| --- | --- | --- |
| Four tabs: Plan, Shop, Pantry, Saved ([PRODUCT.md](PRODUCT.md):23; [FLOW-006.md](FLOW-006.md):7) | Three tabs: Dinners, Shopping List, More (`App/PantryPlanApp.swift`:19, 45-62) [S]; `01-dinners-start.png` [C] | Source |
| No cooking steps ([FLOW-006.md](FLOW-006.md):45); three dinners have steps ([BUILD-006.md](BUILD-006.md):36, research/NEXT-STEPS-2026-11-05.md:24) | All seven starter dinners have steps (`Views/StarterCookingGuide.swift`:24-90) [S] | Source |
| Two solo quesadilla dinners reserve two cans (research/MEAL-PORTIONS-2026-11-07.md:19) | Partial cans are added across dinners before rounding, so one can (`Core/Engine.swift`:329-340) [S]; `09-ingredient-detail.png` [C] | Source |
| No extras editor or share action ([FLOW-006.md](FLOW-006.md):65) | Both exist (`Views/ExtraGroceriesView.swift`; `Views/ShopPantryViews.swift`:129-145) [S] | Source |
| Trial guide: tap "Plan my dinners", then "Open shopping list" ([HOUSEHOLD-TRIAL.md](HOUSEHOLD-TRIAL.md):5-6) | Buttons read "Plan dinners" and "Shopping list" (`Views/PlanView.swift`:31, 374) [S]; `01`, `02` [C] | Fix the guide before a trial |
| Summer Fruit Table is the implemented design ([CLAUDE.md](CLAUDE.md)) | Navy and Oat since November 9, no green (`Views/Theme.swift`:16-41; [DESIGN.md](DESIGN.md) front matter) [S] | Source |
| Kroger pilot steps ([KROGER-PILOT.md](KROGER-PILOT.md)) | Matches source; it is a debug-build, simulator-only path (§8) [S] | Both |

Visual evidence dates: the captures are November 10, light, default text size. The dark and largest-text captures in `.impeccable/review/` are from November 3 and predate the navy and oat palette, so **there is no dark, large-text or VoiceOver evidence for the current look** [D].

## 2. First audience and the reason to switch

No interviews or trial notes exist in the repo, so this whole section is [W] and [P].

| | Two-adult household, one planner | Cooking for one | Family coordinator (4+) |
| --- | --- | --- | --- |
| Plans | Weekend, on the sofa, a few minutes, often by text with the partner | Day by day, often in the store | Weekend, around schedules and what the children will eat |
| Shops | One main trip at one usual store, in person, phone in hand | Small trips, several a week | One big trip, sometimes a club store, sometimes pickup |
| Cooks | Three or four weeknights | Irregularly, wants leftovers | Most nights, repeats a rotation |
| Most frequent problem | Turning "what are we eating" into one list without forgetting things or double-buying | Whole packs are too big; food goes off | Volume, preferences and total spend |
| What the app does for it today | Combined whole-pack list, pantry subtraction, repeat week | The same math, but recipes scale *down* to odd fractions (1/6 onion) with no leftover plan | Works to 8 people, but 7 recipes, no preferences, no sharing |
| What makes them quit | Seven recipes seen in two to three weeks; grams; price typing | Paying the two-person total for one; unplanned leftovers | Too few dinners; one phone only |

**Recommended first audience: a two-adult household where one person plans three or four weeknight dinners and shops in person once a week at one mainstream store.** Three reasons. They plan weekly, so the trigger recurs. One person decides, so the app needs no sharing or preference model it doesn't have. And three dinners a week is the slowest way to exhaust seven recipes.

- **Job.** "When I'm deciding the week's dinners before my main shop, I want one list of the exact packs to buy, after what's already at home, with a rough cost, so I make one trip, forget nothing, and don't pay for food we won't use."
- **Trigger.** The weekly "what are we eating?" moment, usually the day before the shop.
- **Outcome they care about.** Nothing missing at 6 pm on a weeknight; fewer orphaned half-packs; a rough number before the store.
- **Why switch from notes, recipes and the store app.** Notes don't add up ingredients across dinners or know pack sizes. The store app knows prices and packs but not the dinners or the pantry. Pantry Plan is the only one of the three that answers "how many cans for *these* dinners after what I have."
- **Friction that makes them quit.** Running out of dinners, amounts in grams, typing prices every week, and a pantry that goes stale.

**Evidence that would make us pick another.** Pick *cooking for one* if interviews show solo cooks feel pack waste weekly and want a plan that cooks once and eats twice; that needs leftover planning the engine doesn't have. Pick *family coordinator* if the people who return in week two are mostly planning for four or more and ask first for more dinners and a shared list.

### Discussion guide: how do you plan a real week today? (20 minutes)

1. Walk me through the last time you decided what to cook for the week. When was it, where were you, who else was involved?
2. Show me whatever you used: notes, a photo, a recipe app, a store app. What's on it?
3. How did you get from the dinners to the list? What did you check at home first?
4. At the store, what did you buy that wasn't on the list, and what was on the list that you didn't buy? Why?
5. Was there a pack that was bigger or smaller than you needed? What did you do?
6. Did you have a number in mind for the trip? How did you know whether you were near it?
7. Which dinners got cooked? What happened to the ones that didn't, and to the ingredients?
8. What's still in your kitchen from that trip?
9. Which store do you use most, and do you ever order pickup or delivery from it?
10. If one part of this could take less effort, which part?

Ask for the artifact (the note, the receipt) at questions 2 and 4. Do not describe Pantry Plan until the end.

## 3. The current app, fresh install to repeat week

Each step gives the shopper's question, what the screen says, the expected action, and the likely failure and recovery.

### Journey 1: plan three dinners for two, shop, cook

| # | Shopper's question | What the screen communicates | Expected action | Likely failure → recovery |
| --- | --- | --- | --- | --- |
| 1 | "What do I do first?" | Dinners: "5 dinners for 2 people", "$60.00 budget, before tax and fees", **Plan dinners**, Change setup, "Demo prices, fictional", More options (`Views/PlanView.swift`:98-149; defaults `Core/Store.swift`:14-16) [S]; `01-dinners-start.png` [C] | Change setup → Dinners − − → Plan dinners | Taps Plan dinners with five dinners ($32.36) [M][W] → Change setup, then the notice "You changed people or dinners. Update the plan to match." (`PlanView.swift`:195-199) [S] |
| 2 | "Is this a good plan? What will it cost?" | "$18.22 of $60.00 budget", "Demo prices, fictional ›", "3 dinners for 2 people", **Shopping list**, three dinner names, "Tap a dinner to cook it or swap it." (`PlanView.swift`:152-180, 224-259; `Views/BasketViews.swift`:51-54) [S]; layout as in `02-dinners-plan.png` [C] | Read the dinners; open one | Reads $18.22 as a real estimate: the fictional label is a small link under the headline [W]. Dinner names carry no description, so "is this enough food?" has no answer here [W] |
| 3 | "I don't want breakfast for dinner. What else is there?" | Dinner 3 → "Swap this dinner" opens a menu of six recipe names (`Views/DinnerIngredientViews.swift`:120-161) [S]; `03-dinner-detail.png` [C] | Choose Chicken & black bean rice bowls | The menu shows names only. The $7.88 increase appears one screen back, on Dinners [S][W] → "Undo swap" on the dinner or on Dinners (`PlanView.swift`:228-235) [S] |
| 4 | "I already have rice. How do I tell it?" | Dinners → Week options (collapsed) → Check your pantry → "White rice · This plan needs 300 g · 300 g to buy", a number field in grams (`PlanView.swift`:296-360; `Views/ShopPantryViews.swift`:427-462) [S]; same screen at 150 g in `17-plan-pantry.png` [C] | Type 300 → "Covered by your pantry"; total $24.11 | Can't find the pantry [W]. Doesn't know the rice in grams [W]. Types "1.5" → "White rice: whole numbers only — decimals are not rounded for you." (`Core/Engine.swift`:159), planning is blocked and the list stops accepting checks (`App/AppModel.swift`:295-300; `ShopPantryViews.swift`:24, 46-57, 89) [S] → clear the field |
| 5 | "What exactly do I buy?" | Shopping List: "$24.11", "Demo prices, fictional · Before tax and fees", Add store prices, "Tap a grocery to check it off.", Shop a local store, rows by department such as "Chicken breast · 1 × 680 g tray · $6.99 ⓘ" (`ShopPantryViews.swift`:156-190, 227-246; `BasketViews.swift`:333-355) [S]; `08-shopping-list.png` [C] | Read down the list | Pack labels are metric only. The package itself prints grams, but shelf tags and store apps lead with ounces and pounds [W] |
| 6 | "I also need paper towels." | Below every dinner grocery: Add a grocery → name, "Number of packs", "Price per pack (optional)" (`ShopPantryViews.swift`:96-106; `ExtraGroceriesView.swift`:62-153) [S] | Add with no price | After adding, the top figure gains the small label "Dinner groceries" and an Extra groceries block says "$0.00 known · 1 item without a price · Separate from your dinner budget" (`ShopPantryViews.swift`:166-168; `ExtraGroceriesView.swift`:15-23) [S]. Nothing at the top says the trip costs more than $24.11 [W] |
| 7 | In the aisle: "Got it." | Tap a row: strikethrough, "1 of 9 picked up", a bar, Hide picked up (`ShopPantryViews.swift`:227-246; `BasketViews.swift`:368-414) [S]; `08` [C] | Check off; tap again to undo | The ⓘ sits at the right edge beside the price, under a right thumb [W]. Checks are saved on every tap (`AppModel.swift`:512-520, 168-178) [S]. After the app is closed it reopens on Dinners, and Hide picked up is off again (`PantryPlanApp.swift`:23; `ShopPantryViews.swift`:10) [S] |
| 8 | "The shelf only has 8 oz bags of cheese." | The row still says "1 × 454 g bag · $4.29" | Either check it off as is, or ⓘ → Add price → "Number of packs", "Price per pack" (`Views/PricesView.swift`:184-402) [S]; `11-pack-price.png` [C] | The form has no pack size, so the app cannot check the packs cover 150 g. Saving one price changes the whole list to "Your list prices": **"Total incomplete · $2.50 known · 7 items without a price"** and, on Dinners, "$2.50 known of $60.00 budget. 7 items have no price." (`Core/ShoppingPresentation.swift`:103-124; `ShopPantryViews.swift`:158-161, 324-335; `BasketViews.swift`:77-81) [S]. The $2.50 is my example price |
| 9 | "Everything's in the cart. Now what?" | A pinned bar: "Everything is picked up." **Cook a dinner** → Dinners → a dinner → See cooking steps (`ShopPantryViews.swift`:38-39, 116-118, 214-225; `DinnerIngredientViews.swift`:48-55) [S] | Open a dinner, cook | If one grocery was out of stock the bar never appears, because it needs every item checked [S]. Steps give grams and ask for a food thermometer (`StarterCookingGuide.swift`:54-62) [S] |

### Journey 2: save, then reuse a week later for four

| # | Shopper's question | What the screen communicates | Expected action | Likely failure → recovery |
| --- | --- | --- | --- | --- |
| 1 | "Keep this week." | Dinners → Week options → Save this week, name prefilled "Week of …", footer "Keeps a copy of your dinners, pantry amounts, dinner prices, and dinner checks." (`PlanView.swift`:316, 545-583) [S] | Save | Extras are not saved (`AppModel.swift`:735; `PlanView.swift`:561-563) [S]. The save action is inside a collapsed row |
| 2 | "Same dinners, but four of us this week." | The reuse sheet reads the household from current settings and shows it as text: "Cooking for 4 today · This week was saved for 2" (`AppModel.swift`:764-766; `Views/ReuseSavedPlanView.swift`:63-64) [S]; `23-reuse-plan.png` [C] | First Dinners → Change setup → People 4. Then More → Saved weeks → the week → Reuse this plan → Replace current plan | After changing People, Dinners offers **Update plan**, which plans new dinners. For four, with 100 g of rice recorded, it picks quesadillas, lentil soup and breakfast wraps ($22.00), not the saved three [M]. A confirmation appears because a swap was made (`PlanView.swift`:82-86, 387-393) [S]. Meanwhile the list says "These dinner groceries are for your previous setup" and takes no checks (`ShopPantryViews.swift`:46-57) [S] |
| 3 | "What changed?" | "$33.98 of $60.00, $26.02 left", "Cooking for 4 today", "1 item in your pantry today · This plan uses 1 of them first", the three dinners, "Using this plan replaces your current dinners and clears their shopping checks. This saved week stays as it is." (`ReuseSavedPlanView.swift`:53-122) [S] | Replace current plan | The pantry line doesn't name the item or the amount [S]. Nothing lists which packs changed [S] |
| 4 | "Do my prices come back?" | In a price form, "Fill in previous price" appears only when this week's amount to buy equals the saved week's (`AppModel.swift`:619-638; `PricesView.swift`:318-344) [S] | Re-enter prices | Every amount in the sample week changes when the household doubles (eggs 4 → 8, tortillas 4 → 8, cheese 150 g → 300 g and so on) [M], so none of last week's prices is offered |
| 5 | "And the budget?" | Recomputed from today's budget, prices and pantry (`AppModel.swift`:749-767) [S] | — | A price recorded in Prices → My recorded does carry across weeks (`Store.swift`:329-337), but the trial guide uses list prices, which don't [S][D] |

**What happens to checks, saved prices and the budget when the plan changes** [S]:

- *Swap or undo.* A check is stored under a key made from price source, grocery, pack size and pack count (`Core/Store.swift`:149-154). Same pack count: the check stays. Different count: the row is unchecked with no message. In the sample week a shopper who had checked one can of black beans before the swap finds beans unchecked at two cans, with no note that one is already in the cart.
- *Swap after pricing.* A list price is tied to the exact amount needed. Any change un-prices the grocery and unchecks it, even when the same pack would do (`AppModel.swift`:609-614; `ShoppingPresentation.swift`:113-129). In the sample week the swap changes the amount of six of eight groceries.
- *Plan again, reuse, start a new week.* Dinner checks and list prices are cleared (`AppModel.swift`:313-317, 777-779; `Store.swift`:329-337). The first two warn first.
- *Changing people or dinners.* The plan becomes stale: list prices are ignored and the checklist is read-only until the plan is updated (`AppModel.swift`:140-143, 602-606; `ShopPantryViews.swift`:24, 89).
- *Budget.* Always recomputed. With sample prices it is a comparison between two made-up quantities.

### Where a first-time shopper could stall, in order [W]

1. First screen: the default is five dinners, the fields are behind Change setup, and nothing says what tapping Plan dinners will produce.
2. Pantry: under Week options, in grams.
3. The first shelf price: the total disappears.
4. Local stores: the picker opens on Kroger every time (`Views/LocalStoresView.swift`:4) and, in the installable build, offers a link and one sentence (lines 20-28) [S].

### The most damaging mistakes for a returning shopper

1. **A stale pantry removes food from the list.** The pantry "never reduces your pantry automatically" (`ShopPantryViews.swift`:393-395) and the only reminder is a footnote under the list (line 301) [S]. Week 1: 300 g of rice entered, then cooked. Week 2 for two: rice shows "Covered by pantry", the list has no rice, and two dinners can't be made [M]. For four the same stale figure happens to be harmless, because one bag still covers it [M].
2. **"Update plan" replaces the dinners** when the shopper only meant to change the head count (journey 2, step 2).
3. **Pricing work evaporates** on a swap, a re-plan, a reuse or a new week.
4. **Editing people or a pantry amount mid-trip freezes the checklist** until the plan is repaired.

States that affect the journey and are handled [S]: an invalid pantry amount blocks planning with a named field and a Go to Pantry button (`PlanView.swift`:186-190); a pantry that covers everything shows "Nothing to buy · Your pantry covers this plan." (`ShopPantryViews.swift`:311-322); unreadable storage blocks edits and offers a retry (`PantryPlanApp.swift`:32-43).

## 4. Prioritized evidence

Ranked by harm to the central question: a list the shopper trusts, shopped, then cooked.

| # | Trigger | Shopper consequence | Evidence | Proposed change | How to test |
| --- | --- | --- | --- | --- | --- |
| 1 | Shopper saves one shelf price, as the trial guide asks | The only total collapses to "Total incomplete". The form has no pack size, so pack counts are the shopper's own arithmetic | §3 journey 1 step 8 [S]; simulator note "$2.40 known, with 11 of 12 prices missing" ([BUILD-006.md](BUILD-006.md):32) [D]; [HOUSEHOLD-TRIAL.md](HOUSEHOLD-TRIAL.md):6 [D] | Optional pack size on the form; app suggests the pack count; part-priced list shown as "4 of 9 priced · $11.75 so far" (§6) | After pricing one grocery, ask "what is this number, and what isn't in it?" |
| 2 | Week 2 uses a pantry amount from week 1 | Under-buying: a dinner can't be cooked | §3 mistakes 1 [S][M] | Before any new or reused plan, list each pantry item the plan relies on, with "Still have it" and "Used it up" | Seed a stale amount; see whether the participant catches it on the reuse screen |
| 3 | Shopper has rice but not its weight | Skips the pantry (over-buys) or types a guess | Grams-only field, three levels down (`PlanView.swift`:296-360; `ShopPantryViews.swift`:419-462) [S]; `17` [C] | "I have enough for this plan" on the grocery, which fills the visible amount; pantry reachable from the list row | "You already have rice." Count taps and help needed |
| 4 | Shopper swaps a dinner after checking or pricing items | Checks and prices vanish silently | §3 "what happens to checks" [S][M] | Carry rule and a "changed since you checked" notice (§7) | Check beans, swap, ask "what's in your cart and what's left?" |
| 5 | Household size changes for a repeat week | Wrong path replans the dinners; list frozen meanwhile | §3 journey 2 step 2 [S][M] | People control inside the reuse review; "Keep these dinners for 4" beside "Plan new dinners" | "Same dinners, four people." Watch the route |
| 6 | Second week | Prices re-typed from nothing | `AppModel.swift`:619-638 [S]; §3 journey 2 step 4 [M] | Offer the last recorded pack (size, price, date, store) whatever the amount | Week-two follow-up: how many prices re-entered |
| 7 | First run | Five-dinner default; a budget the shopper never set shown as theirs; sample dollars read as real | `Store.swift`:14-16; `PlanView.swift`:113-119 [S]; `01`, `02` [C]; reading is [W] | Plan-first, three-dinner default, "Sample estimate" wording (§5) | First-run A/B in the prototype |
| 8 | Any unmatched or sold-by-weight grocery in the Kroger review | The whole handoff is blocked; no way to leave one item on the checklist | `LocalStoresView.swift`:180, 284; `Core/LocalStores.swift`:36 [S] | "Keep on my checklist" per item; send the rest (§8) | Prototype task 4 |
| 9 | Kroger review shows the need in grams and products in ounces; the picker shows price per pack, not the total | Shopper must convert 500 g and multiply | `LocalStoresView.swift`:155, 345 [S] | Need in both units; each option shows packs, total and what's left | Prototype task 4 |
| 10 | Shopper uses any store but Walmart | Price form still says "Find at Walmart"; default store label is "Walmart"; the retailer picker forgets its choice | `PricesView.swift`:254-260, 527-534; `Core/Prices.swift`:5; `LocalStoresView.swift`:4 [S]; `11` [C] | One remembered store drives the link, the label and the picker | Source check, then a device check of each link |
| 11 | Strict whole-pack rounding on a near miss | Two trays of chicken for a 20 g gap; +$6.99 | §1 [M]; `Engine.swift`:352 [S] | Flag a "close call" and let the shopper choose one pack; never decide it silently | Show the four-person list; ask what they'd buy |
| 12 | One item out of stock | "Cook a dinner" never appears; no "couldn't get it" state | `ShopPantryViews.swift`:38-39 [S] | "Couldn't find it" on a row; trip can finish with it open | Aisle task with one item unavailable |
| 13 | App closed mid-trip | Reopens on Dinners; Hide picked up reset | `PantryPlanApp.swift`:23; `ShopPantryViews.swift`:10 [S] | Reopen on the list while a trip has checks; remember the filter | Device: lock, kill, reopen |
| 14 | A can is half used | The leftover half can is shown nowhere: leftovers are computed in whole cans | `Engine.swift`:340, 372-373; `DinnerIngredientViews.swift`:224-227 [S] | Show the fraction in the "why" view (§6) | Ask "what will be left over?" |
| 15 | Reading a row with VoiceOver | "1 × 907 g bag" and a combined label may read poorly; not verified | `BasketViews.swift`:381-413 [S] | Explicit spoken labels (§7) | Device with VoiceOver |

## 5. Two ways to reach a useful plan

Same household (two people, three dinners, $60) and the same starter dinners in both.

### Option A: plan first

- **First viewport.** Title "Dinners". One line: "A starter plan for this week. Change anything." Then "3 dinners for 2 people · Change", a card "Sample estimate · $18.22 of your $60.00 dinner budget", the button **Shopping list · 8 groceries**, and the three dinners.
- **Editable defaults.** People 2, dinners 3, budget $60, all behind one "Change" that opens the same three controls Option B asks up front.
- **Navigation.** Dinners, Shopping list, More, as today.
- **Pantry.** On the list, per grocery, where the amount needed is visible.
- **Into shopping.** One tap.

### Option B: three questions first

- **First viewport.** "Three quick questions · You can change any of these later." People (stepper), dinners this week (stepper), dinner grocery budget (field, may be left blank). Button **Make my plan**. Footnote: "Pantry and store come later, on your shopping list."
- **Then** the same Dinners screen as A, without the starter-plan line.
- **Pantry and shopping** as in A.

A pantry question does not belong before the plan in either option. Until dinners are chosen the app cannot say how much rice is "enough", so a pre-plan check could only record that rice exists.

### Comparison

All counts are from my walkthrough of the designs and of current source, not measurements.

| Criterion | Today's app | Option A | Option B |
| --- | --- | --- | --- |
| Taps from launch to a three-dinner list for two | 5 (Change setup, −, −, Plan dinners, Shopping list) | 1 | 3 to 6, plus typing the budget |
| Decisions before the first list | 1 to 3 | 0 | 3 |
| Does the shopper own the budget number? | No: $60 is a default | No: $60 is a default they can change | Yes: they typed it, or left it blank |
| Changing one dinner | Dinner → Swap menu, names only | Dinner → Swap, each option shows its effect on the list | Same as A |
| Worst default | Five dinners | **People.** A family of four that doesn't notice "2 people" under-buys everything | None, but the list arrives later |

**Decisions that can wait:** pantry, store, shelf prices, which recipes are allowed, saving, AI. **Defaults that cause rework or surprise:** people first (wrong quantities, silently), then dinner count, then a budget nobody chose.

**Test A first.** The app's value is only visible on the list, A gets there in one tap, and with seven recipes B's questions change little. A's risk is concentrated in one line of text, so the design repeats "3 dinners · 2 people" at the top of the shopping list as well.

**What would reverse it** [P]: two or more of six participants in A go to the list with the wrong household size and don't notice; or participants in A cannot say what "$60.00" refers to while those in B can; or B's participants reach the list in under a minute anyway.

## 6. Quantities, estimates and budget states

### One vocabulary

| Engine value (`Core/Engine.swift`:224-245) | Today's labels | Proposed label | Sample: black beans after the swap |
| --- | --- | --- | --- |
| `needed` | "Recipes need" or "Shopping quantity" | **Your dinners need** | 1½ cans |
| per-dinner use | "Dinners that use it" | listed under it | Quesadillas ½ can · Rice bowls 1 can |
| `pantryUsed` | "Use from pantry" or "Whole items from pantry" | **You have at home** | None |
| `toBuy` → `packages` | "Still need to buy", "Packages 2 × 1 can (439 g)" | **So you buy** | 2 cans |
| `purchasedLeftover` | "Left after cooking" or "Extra whole items" | **Left over** | ½ can |
| price × packs | "Estimated cost" | **Sample price** or **Your price** | $0.89 each · $1.78 |

Today the labels change depending on whether a grocery has partial portions (`Views/DinnerIngredientViews.swift`:201-205, 225) [S]. One set of words is easier to learn.

**At a glance** (the list row): name, "2 cans", price. **On opening** (the "why" view): the five lines above and one sentence, "Stores sell whole cans, so 1½ rounds up to 2."

### The bean example

- Planner's plan: quesadillas use ½ can. Buy 1 can. ½ can left over. `09-ingredient-detail.png` shows today's version of this [C].
- If another dinner uses the rest (quesadillas twice): ½ + ½ = 1 can. Still buy 1. Nothing left. The second night is free [M].
- After the swap to rice bowls: ½ + 1 = 1½. Buy 2. ½ can left [M].

### When the shelf pack differs from the assumption

Week 2 needs 500 g of rice (17.6 oz). The sample list assumes a 907 g (2 lb) bag: 1 bag, about 14 oz left. If the shelf has only 16 oz (454 g) bags, one bag is 46 g short, so it takes 2 bags, with the same 14 oz left over [M].

Today the shopper finds this out alone: the price form shows "Still need 500 g" and asks for "Number of packs" (`PricesView.swift`:252-301) [S]. Proposed row and sheet [P]:

> **White rice** · 1 bag, 2 lb (907 g)
> *Different pack on the shelf?*
> Pack size `16` `oz` → "One 16 oz bag is 1.6 oz short. **2 bags** cover it, with about 14 oz left."
> Price per pack `$ 1.39` → "2 bags · $2.78"

### Five price states that must not blur

| State | Where the number comes from | In a displayed total? | Proposed wording [P] |
| --- | --- | --- | --- |
| **Sample** | Made-up catalog prices (`SampleData.swift`:21-38) | Yes, in the *sample estimate* only | "Sample estimate $26.10 · made-up prices, not your store's" |
| **Recorded** | The shopper's own shelf price with pack size and date | Yes, in *your prices* only | "Your price · $1.39 for 16 oz · Nov 11 at Kroger" |
| **Unknown** | Nothing recorded, or no sample price (chili seasoning, `SampleData.swift`:38) | Never, and never as $0 | "No price yet" |
| **Partial** | Some groceries priced by the shopper | The priced ones, stated as a count | "$11.75 so far · 4 of 9 priced" |
| **Store quote** | A retailer lookup at one store, minutes old | Yes, in the *pickup estimate* only | "Kroger pickup estimate $22.80 · checked 2:14 PM · before tax, fees and substitutions" |

Sample and recorded figures are never summed, in line with the product rule that recorded prices never fall back to sample values ([CLAUDE.md](CLAUDE.md), product invariants).

**Why an unpriced grocery cannot count as free.** Swap in the chili and the list is $27.58 for the twelve groceries that have a sample price, plus chili seasoning with none [M]. With a $28 budget, counting the packet as $0 would say "within budget" and the shelf would make it false. The engine already refuses (`Engine.swift`:265-274) [S]; the wording should say so in the shopper's terms.

**What moves a total:** swapping a dinner, people, dinners, a pantry amount, a pack size or price, the price source. **What doesn't:** checking items off, hiding picked-up items, extras (always separate).

### Exact copy for six states that are easy to misread [P]

| State | Today [S] | Proposed |
| --- | --- | --- |
| Sample total | "$26.10 of $60.00 budget" then the link "Demo prices, fictional" | **Sample estimate** / "$26.10 of your $60.00 dinner budget" / "Made-up sample prices, not your store's. Add shelf prices on your list to make this real." |
| First shelf price, before saving | no warning | "From now on this list adds up **your** prices. Groceries you haven't priced will say 'No price yet'." |
| Part-priced list | "Total incomplete" in the warning color, "$11.75 known · 5 items without a price" | "**$11.75 so far** · 4 of 9 priced" / "5 groceries have no price yet, so this isn't a total." / "Can't tell yet whether this fits $60.00." |
| Over budget, some unpriced | "Over budget by at least $3.20" | "Already **$3.20 over** your $60.00 dinner budget, with 2 groceries still unpriced." |
| Over budget, all priced | "Over budget by $6.10 · Basket $26.10 vs $20.00 budget." | "**$6.10 over** your $20.00 dinner budget. Every dinner is still covered. Swap a dinner or mark what you have at home." |
| Unpriced extra | "$0.00 known · 1 item without a price · Separate from your dinner budget" | Under the estimate: "**Not counted:** Paper towels (extra, no price yet)." |

The over-budget rows use a $20 budget on the swapped plan as the example ($26.10 − $20.00 = $6.10) [M]; the $11.75 and $3.20 figures are illustrative.

## 7. The shopper in the aisle

The list is the working screen. Proposals are [P]; what exists is cited.

**What works today** [S]: department groups (`ShoppingPresentation.swift`:46-79); the whole row is the check target, at least 60 pt tall, with a check glyph that scales with text (`BasketViews.swift`:368-411); tap again to undo; Hide picked up; checks saved on every tap; nothing on the list needs a network connection; large-text layouts move the price under the name and take the Cook bar out of the pinned area (`BasketViews.swift`:396-403; `ShopPantryViews.swift`:80, 116-118).

**Scanning.** Keep department order. Add one visible filter above the list, "Left to buy · All", so the list shortens as the trip goes. Repeat "3 dinners · 2 people" under the title.

**Check target and details.** Keep the full-row check. Replace the ⓘ glyph with a labelled "Why?" button, as tall as the row and set off by a hairline, so it reads as a question and has a clear edge. It still sits at the right. Whether a right thumb hits it by accident is a device question; the alternative to try is the same button under the quantity.

**Undo.** After a check, a five-second bar: "Tortillas picked up · Undo". Tapping the row again still works.

**Adding an extra.** Move "Add a grocery" to a fixed row directly under the progress line.

**Resuming.** While a trip has at least one check and isn't finished, reopen on the list with the filter as it was left.

**Left to buy with something missing.** Each row gets "Couldn't find it". The trip can finish with those rows open, and they stay on the list for next time.

### Which checks carry forward

A check means *this many packs of this grocery are in my cart*.

| What changed | Today [S] | Proposed |
| --- | --- | --- |
| Need changed, same pack count (eggs 10 → 4, still 1 dozen) | Stays with sample or recorded prices. Dropped, with the price, if a list price was entered | Stays |
| Pack count went up (beans 1 → 2 cans) | Unchecked, no message | Row shows "**1 of 2 in your cart** · pick up 1 more"; counted as not finished |
| Pack count went down (beans 2 → 1) | Unchecked, no message | Stays checked; note "You have 2, you now need 1" |
| Grocery left the list | Disappears; its check is kept invisibly and returns if the swap is undone (`AppModel.swift`:479-498) | Moves to "In your cart, no longer needed" until dismissed |
| New grocery | Appears unchecked | Appears unchecked, marked "New" until seen |
| Pack size edited, same count | Stays (`AppModel.swift`:700-706) | Stays |
| Pack size edited, count changes | Cleared | "1 of 2 in your cart" |

A notice at the top of the list names every change once: "Your list changed after the swap. New: Chicken breast. Black beans: now 2 cans, and you have 1 in your cart."

**Trace, pack size change.** Week 2, frozen vegetables, 340 g needed. The shopper checked "1 bag, 12 oz". The shelf has 10 oz (283 g) bags; they enter 10 oz. One bag is 2 oz short, so the row becomes "1 of 2 in your cart".

**Trace, swap after checks.** Week 1: tortillas and one can of beans are checked, then the swap to rice bowls. Tortillas stay checked (still one pack). Beans become "1 of 2 in your cart". Chicken breast is "New". The estimate moves from $18.22 to $26.10.

**Poor reception.** The list, checks, details and price entry work offline [S]. Links to stores, "Find at …" and any store review need a connection; they should say "Needs a connection" when there is none instead of opening a blank browser [P].

**Larger text.** Source has the adaptive layouts; no capture shows the current palette at accessibility sizes. Controls to check on a device: the row at the largest size, the "Why?" button wrapping, the filter, the changed-list notice.

**VoiceOver.** Today a row is one button whose label is built from its visible text, with the value "Picked up" or "Not picked up", followed by a second button "Details for Carrots" (`BasketViews.swift`:300-311, 381-413) [S]. Proposed spoken label: "Black beans. 2 cans. One dollar seventy-eight. 1 of 2 in your cart." Expected order on the list: title → household line → estimate → what isn't counted → progress → filter → changed-list notice → department heading → each row (check, then Why) → extras → Shop a local store. Controls to test: row toggle and its announcement, the undo bar being reachable before it disappears, the filter's selected state, the notice being announced when it appears.

Every item in this section needs a physical device before it is called done. None has been run.

## 8. Handoff to local stores

### Five different things

| Rung | What it is | What the shopper can rely on afterward |
| --- | --- | --- |
| Storefront link | Opens the store's site or app | Nothing has moved; the list is still in Pantry Plan |
| Product match | A specific product and size chosen for one grocery | A candidate, at that store, at that moment |
| Reviewed basket | Every grocery matched, left on the checklist, or awaiting a choice, with an estimate | An estimate before tax, fees and substitutions |
| Cart write | Those products added to the shopper's account cart | Items are in a cart; nothing is ordered or paid |
| Order | The shopper checks out at the retailer | The retailer's total, time slot and substitutions |

### What exists today

| | Kroger | Walmart | Sam's Club | Harps |
| --- | --- | --- | --- | --- |
| Storefront link (`Core/LocalStores.swift`:7-14) [S] | Store search | Store finder | Club finder | Online storefront |
| Search link per grocery | — | "Find at Walmart" on every pack-price form, whatever the store (`PricesView.swift`:254-260) [S] | — | — |
| Product match, reviewed basket, cart write | Debug build only, in the simulator, through a gateway on the same Mac, with developer credentials and a Kroger sign-in (`LocalStoresView.swift`:20-26, 37; `LocalStores.swift`:181; [KROGER-PILOT.md](KROGER-PILOT.md):7-24) [S][D] | None. Access not requested ([WALMART-FEASIBILITY.md](WALMART-FEASIBILITY.md):14-19) [D] | None | None |
| Order, order history | Never in the app | External link to Walmart purchase history ([ORDER-HISTORY-ACCESS.md](ORDER-HISTORY-ACCESS.md):8) [D] | — | — |
| In the installable build | "Use your checklist while shopping at Kroger." | "Choose your location on Walmart's site. Keep Pantry Plan's checklist handy while shopping." | same sentence | same sentence |

So for a household in a trial, **all four stores are a link out plus the checklist** (`LocalStoresView.swift`:20-28) [S].

**Kroger pilot boundaries, from source** [S]: store search is limited to the Kroger chain filter and five-digit ZIPs (`gateway/kroger.js`:104-105). Product lookups ask for curbside items at one location, drop out-of-stock items, and take the promo price when there is one (lines 116-129). Sign-in asks only for permission to add to the cart (line 141). The cart call adds items with a pickup setting to whatever is already in the cart, cannot choose the store, and is attempted once per sign-in (lines 153-160). A review older than five minutes must be redone (`LocalStoresView.swift`:236-244, 285-290). Extras are excluded (line 191). None of this has been exercised against Kroger in this study.

**External checks, November 11, 2026** [X]: Kroger's developer site and Instacart's developer page both reset the connection, so the Kroger API description rests on the gateway source and the repo's November 5 reading (research/NEXT-STEPS-2026-11-05.md:39-41) [D]. Harps' storefront page loads product images from an Instacart domain and links a pricing policy, which suggests an Instacart-run storefront whose prices may differ from the shelf; that is an inference. A search found no public Sam's Club API for carts or member prices; absence in a search is not proof. Sam's Club requires membership to shop.

### The 500 g rice choice

Week 2 basket for four: nine dinner groceries plus paper towels. All store data below is **sample data in the style of the captures ("Example Kroger"), not Kroger prices**.

**Review screen** [P]

> **Kroger pickup basket** · Example Kroger · Change store
> **Pickup estimate so far $20.31** · 7 of 9 dinner groceries · checked 2:14 PM · before tax and fees
>
> **Needs your choice (1)**
> White rice · Buy 500 g (17.6 oz). We couldn't pick a bag for you. · *Choose*
>
> **Ready to send (7)**
> Eggs · Large Eggs, 12 ct · 1 · $2.79
> Shredded cheese · Shredded Cheddar Cheese, 16 oz · 1 · $4.49
> Black beans · Canned Black Beans, 15 oz · 3 · $3.57
> Flour tortillas · Flour Tortillas, 10 ct · 1 · $2.99
> Salsa · Medium Salsa, 16 oz · 1 · $2.69
> Soy sauce · Soy Sauce, 10 fl oz · 1 · $2.29
> Frozen mixed vegetables · Frozen Mixed Vegetables, 12 oz · 1 · $1.49
>
> **Staying on your checklist (2)**
> Chicken breast · Sold by weight at this store, so there's no fixed pack to send.
> Paper towels · Extra grocery. Extras aren't sent to stores.
>
> `Choose a rice to continue`

**Choice sheet** [P]

> **White rice** · Your dinners need 600 g. You have 100 g at home. Buy 500 g (17.6 oz).
>
> ◯ **1 bag · 32 oz** · Long Grain White Rice · **$2.49** · covers it, about 14 oz left · *estimate becomes $22.80*
> ◯ **2 bags · 16 oz each** · Long Grain White Rice · $1.39 each, **$2.78** · covers it, about 14 oz left · *estimate becomes $23.09*
> ✕ 1 bag · 16 oz · $1.39 · **1.6 oz short** for two rice dinners
> ◯ **Keep rice on my checklist** · Buy it in the store yourself. · *estimate stays $20.31*
> Search Kroger for another rice

Pack count and estimate, by choice [M]:

| Choice | Groceries sent | Packs sent | Estimate | Stays on the checklist |
| --- | ---: | ---: | ---: | --- |
| 1 × 32 oz | 8 | 10 | $22.80 | Chicken breast, Paper towels |
| 2 × 16 oz | 8 | 11 | $23.09 | Chicken breast, Paper towels |
| Keep on checklist | 7 | 9 | $20.31 | White rice, Chicken breast, Paper towels |

The estimate is never called a total while chicken is unpriced: "Pickup estimate $22.80 for 8 of 9 dinner groceries. Chicken breast isn't included."

**Before continuing** [P]

> **Add 8 groceries to your Kroger cart?**
> - Adds 10 packs to whatever is already in your Kroger cart.
> - Does **not** place an order, pay, or pick a pickup time. You do that at Kroger.
> - Kroger's cart shows the real prices. Ours is an estimate from a few minutes ago.
> - Choose Example Kroger as your pickup store there. Pantry Plan can't set it for you.
> - Staying on your Pantry Plan checklist: Chicken breast, Paper towels.
>
> `Add to Kroger cart` · `Not yet`

**After** [P]: "Sent to your Kroger cart at 2:16 PM. Next: open your Kroger cart and check the 8 groceries; choose Example Kroger and a time; pay at Kroger. That places the order. Pantry Plan can't see your cart or your order." On the list, the eight groceries show "In Kroger cart" and the other two stay open.

**Other states** [P]

| State | Copy and behavior | Today [S] |
| --- | --- | --- |
| Change store | "Changing store clears these matches and prices." Then a fresh lookup | Clears silently (`LocalStoresView.swift`:99-104) |
| Stale quote | "Prices checked 6 minutes ago. **Refresh prices**" re-checks the same products in one tap | "Some prices are more than five minutes old. Choose those products again" one at a time (line 289) |
| Lookups unavailable | "Kroger lookups aren't available right now. Your checklist still works." `Open Kroger` `Try again` | Similar sentence (`LocalStores.swift`:161) |
| Uncertain cart write | "We couldn't confirm this reached Kroger. **Look at your Kroger cart before trying again.** Sending again would add everything twice." `I checked: they're there` `I checked: they're not there` | Same instruction, no follow-up choices (`LocalStores.swift`:164; `LocalStoresView.swift`:305-308) |

**Does a bulk pack at Sam's Club change what to highlight?** Yes. A 25 lb bag covers 500 g with about 23.9 lb left [M]. Pack price alone would make it look like the same decision as the 2 lb bag. Highlight, in this order: what will be left over ("about 21 more weeks like this one"), the fact that the whole bag counts against *this* week's dinner budget, and only then a price per pound, and only when both sizes are known. Membership and member prices are stated as unknown to the app.

### Handoff improvements that add value before more access, ranked

1. **Say what each store can do, before the tap.** One line per store on the store screen.
2. **Remember the store** and use it for the picker, the price label and the search link.
3. **A search link per grocery for the chosen store**, not Walmart for everyone. Each store's search address needs checking on a device first.
4. **Share the list in the store's own terms**: whole packs with ounces and pounds, grouped by department.
5. **Capture pack size with the shelf price**, so next week's list starts from real packs at that store.
6. **In the Kroger pilot: let one grocery stay on the checklist**, show the need in ounces, and show each option's total and leftover. This only matters when the owner runs the pilot.

## 9. Meals worth repeating

### Three starter dinners, as written for two

| | Egg fried rice with vegetables | Black bean & cheese quesadillas | Chicken & black bean rice bowls |
| --- | --- | --- | --- |
| Amounts [M] | 4 eggs, 150 g dry rice, 170 g frozen vegetables, 23 ml soy sauce | 4 tortillas, ½ can beans, 100 g cheese, 75 g salsa | 350 g chicken, 150 g dry rice, 1 can beans, 125 g salsa, 50 g cheese |
| Ingredient clarity | Rice by dry weight only; needs a scale. "A little cooking oil" is not on the list, and says so | Clear. Tortilla size unspecified | Chicken by weight; trays are priced by the pound |
| Portions | 2 eggs and 75 g dry rice each: plausible [W] | Two folded tortillas each: plausible, light [W] | 175 g raw chicken, 75 g dry rice and half a can of beans each: generous [W] |
| Steps (`StarterCookingGuide.swift`) [S] | Four (lines 26-34). Rice "as directed on the package". Asks for 160°F | Four (35-42). "The portion shown in Ingredients" | Five (54-62). Asks for 165°F with a thermometer |
| Left over if this were the only dinner [M] | 8 eggs, 757 g rice, 170 g vegetables, 273 ml soy sauce | 6 tortillas, ½ can beans, 354 g cheese, 379 g salsa | 330 g raw chicken, 757 g rice, 329 g salsa, 404 g cheese |
| When servings change [S][M] | Scales exactly; 8 people need a very large pan, and the step says to work in batches | For one: ¼ can of beans | For four: 700 g against a 680 g tray |

Issues the source establishes: no cooking or preparation times anywhere, by design ([PRODUCT.md](PRODUCT.md):33); every dinner is "Sample, unvalidated" on screen (`DinnerIngredientViews.swift`:45); weights only, no cups or spoons; two dinners need a thermometer; leftovers are listed per grocery but nothing plans their use, and 330 g of raw chicken is the one that can't wait.

**A real cooking trial has to verify:** whether the portions feed the stated people; time to the table, measured, not guessed; whether the steps can be followed without a scale or thermometer; rice and water behavior as written; pan size at four and eight; what was substituted; what was actually left.

### From a finished list to the first dinner [P]

Today: finish every row → "Cook a dinner" → Dinners → tap a dinner → See cooking steps. Proposed: when the trip is finished (all rows picked up or marked "couldn't find it"), the list shows the dinners themselves, "Cook tonight: Egg fried rice · Quesadillas · Rice bowls", each opening its steps directly. A dinner with a missing ingredient says which one.

### What a saved week keeps and what is recalculated

| Kept in the snapshot (`Core/Store.swift`:57-69, 301-313) [S] | Recalculated on reuse (`AppModel.swift`:749-788) [S] |
| --- | --- |
| Name and date; the dinners in order; people; budget; the pantry amounts those dinners used; every price and pack size as it was; dinner checks; list prices | Amounts for today's people; today's pantry; today's budget; today's price source and prices; a fresh, unchecked list |
| Not kept: extra groceries | Cleared: the current plan's checks and list prices |

Proposed reuse review [P]: a people control on the sheet; the pantry items this plan relies on, by name, with "Still have it" and "Used it up"; and a "what changes on the list" block ("Chicken breast: 2 trays, was 1. Black beans: 3 cans, was 2. Everything else: same packs as last week.") [M].

**Smallest improvements likely to make the habit stick** [P], in order: the pantry confirmation above; last week's shelf prices offered again; "Cook tonight" from the finished list; a one-tap "Repeat last week" on Dinners; and, after cooking, "How did it go?" with *Would make again* / *Wouldn't*, which is also the first real recipe evidence the project would own. No times, nutrition, allergen or savings claims are added by any of these.

## 10. AI with narrow, reviewable jobs

**What exists** [S]: AI is reached from Week options and is connected only through a development gateway address in Settings (`PlanView.swift`:320-324; `Views/WeeksSettingsViews.swift`:211-230). A request sends the text, people, dinners, allowed recipes, known ingredients and recorded pantry amounts (`AppModel.swift`:345-354). The reply is validated whole: allowed recipes only, known ingredients, no prices, products, nutrition or safety claims (`Core/MealDraft.swift`:49-165). The shopper keeps or drops each suggestion and can open "See what AI changed" (`Views/AIDraftViews.swift`:176-270). Applying it **re-plans the whole week** from the kept suggestions and clears dinner checks and list prices (`AppModel.swift`:416-451). There is no single-dinner change. Not-connected, cancelled, failed, rejected and stale states all have copy; a draft goes stale when the request, pantry, people, dinners or allowed recipes change (`AppModel.swift`:209-228).

### "Use up these carrots"

| | |
| --- | --- |
| What the app has | The pantry amount, if the shopper entered one in grams. Every recipe's ingredients. Exactly one starter dinner uses carrots: lentil soup (`SampleData.swift`:51-52) |
| What it must ask | How many carrots, when none are recorded. "About how much? A few · Half a bag · A full bag" is enough to rank; an exact weight only if the shopper wants the list reduced |
| What AI adds | Nothing yet. With seven recipes this is a lookup the app can do itself and explain exactly |
| Entry | On the pantry row and on Dinners: "Use up carrots" |
| Review before applying | "**Lentil, carrot & tomato soup** uses 100 g of your carrots (for 2). Swap it in for: Dinner 1 · Dinner 2 · Dinner 3." Each choice shows the list effect, as every swap does, then Apply or Cancel |

### "Swap the dinner that takes longest"

| | |
| --- | --- |
| What the app has | Steps for each dinner, with **no durations**. Cooking times are deliberately absent ([PRODUCT.md](PRODUCT.md):33; evaluation/README.md:54 lists the fifteen-minute request as unsupported) |
| What it must ask | "Which dinner takes you longest?" The shopper knows; the app doesn't |
| What AI would add | A guess presented as a fact. The validator blocks money and health claims but not time claims (`MealDraft.swift`:49-51), so "ready in 15 minutes" would pass today |
| Entry | Not offered as written. On a dinner: "Too much for a weeknight? Swap it" |
| Review before applying | The ordinary swap sheet, with honest facts beside each option: number of steps, number of ingredients, whether it needs a thermometer. A line: "Pantry Plan doesn't have cooking times yet." |

Add time words to the validator's blocked claims before any hosted AI ships, and remove the block only when times have been measured in a kitchen.

**Review pattern for any AI change** [P]: the proposal names the dinner slot it would change; shows dinners, quantities and estimate before and after, computed by the engine; states its inputs ("Used: your request, 2 people, 3 dinners, carrots 400 g"); and changes nothing until Apply. Disconnected: the entry is absent and the ordinary swap is there. Failed or invalid: "That suggestion couldn't be used. Nothing changed." with the ordinary swap. Stale: "Your plan changed since you asked. Ask again."

**Primary entry or contextual?** Contextual. The two jobs above are done better by the engine at this library size, AI is unavailable to trial households, and a whole-plan replacement is the wrong tool for a one-dinner change. Revisit when the library is too large to scan and a per-dinner proposal exists.

## 11. References, prototype and test

### Three interaction references

Read from public pages, not from the apps. No account was used and no in-app screen was captured.

| Reference | What the source establishes [X] | Lesson for Pantry Plan | Where copying it would hurt |
| --- | --- | --- | --- |
| **Instagram**: feed choices | Meta's announcement of two extra feed views, Favorites and Following, both in chronological order, chosen by tapping "Instagram" at the top left of Home, with a UI mock ([Meta, March 23, 2022](https://about.fb.com/news/2022/03/two-new-ways-to-control-your-instagram-feed/); verified by Codex and read by me November 11). A later test reordered the tab bar around the most-used surfaces and added swiping between tabs ([Engadget, October 10, 2025](https://www.engadget.com/social-media/instagram-tests-new-layout-that-puts-the-spotlight-on-reels-and-dms-215407062.html); read November 11) | One list, one quiet control that changes what it shows: "Left to buy · All". Order navigation by use: the list is the working screen | Instagram tucks its control behind the logo, and swiping between tabs invites accidents. In an aisle the filter must be visible and a stray sideways swipe must not leave the list |
| **Uber**: next step and status | Uber's rider guide lays out a trip as numbered steps: enter your destination and confirm the pickup, meet your driver while tracking the car on the map, check your ride against the plate, car and driver photo, then pay and rate ([Uber, How it works](https://www.uber.com/us/en/ride/how-it-works/); verified by Codex and read by me November 11). Its 2023 redesign put trip status on the Lock Screen ([Uber Newsroom, February 22, 2023](https://www.uber.com/newsroom/were-redesigning-the-uber-app-just-for-you); read November 11) | One decision per step and an explicit check before the step that can't be undone: the "Before you continue" sheet. A status line that always names what's next: "Choose a rice to continue" | Uber's sequence is linear and urgent. Planning dinners is neither. Use a sequence only for the handoff, and never show an estimate with the confidence of an arrival time |
| **DoorDash**: basket review | Per-item substitution preferences: Go with Similar Item, Pre-Select Substitutes, Refund this item, Contact Me; with no answer the shopper may choose ([DoorDash Help](https://help.doordash.com/en-us/consumers/article/what-are-customer-substitution-preferences); verified by Codex, and the same article read by me November 11) | Settle each exception on the item, before continuing, and always offer "don't replace it": for rice, "Keep on my checklist" | DoorDash can fall back on a person's judgment. Pantry Plan has no shopper and cannot confirm a substitute still covers the recipe, so there is no silent default |

Visual direction for the study frames: keep the name, the navy and oat tokens in `Views/Theme.swift`:20-41, SF Rounded headings and no green. The more current feel comes from hierarchy (one large figure per screen, one filled button), spacing, and native sheets for choices.

### Prototype blueprint

Frames are 390 × 844. IDs match the clickable prototype and the frame map. Light for every frame; dark for `plan`, `list1` and `kroger`.

| Frame | Name | Key copy | States | Taps |
| --- | --- | --- | --- | --- |
| `start` | Moderator start | "Sample data only. Prices are made up. Nothing is saved or sent." | — | Option A → `plan`; Option B → `setup` |
| `setup` | Three questions (Option B) / Change setup (Option A) | "Three quick questions" · people, dinners, budget · **Make my plan** | Entry from B or from "Change" | → `plan` |
| `plan` | Dinners | "3 dinners for 2 people · Change" · "Sample estimate $18.22 of your $60.00 dinner budget" · **Shopping list · 8 groceries** | Planner's plan; after swap ($26.10, 9 groceries, banner, Undo swap) | Change → `setup`; dinner → `dinner`; button → `list1` |
| `dinner` | Dinner detail | Name, "2 servings", "Sample recipe, not kitchen-tested", ingredients, steps | Four dinners | Swap this dinner → `swap` |
| `swap` | Swap dinner 3 | Each option with its effect: "Chicken & black bean rice bowls · +$7.88 · adds chicken breast and 1 more can of black beans" | — | Option → `plan` (swapped) |
| `list1` | Shopping list, week 1 | "3 dinners · 2 people" · "Sample estimate $26.10" · "Not counted: Paper towels" · "0 of 10 picked up" · Left to buy / All | Before and after swap; rice at home; checks; changed-list notice | Row → check; Why? → `item`; Shop a local store → `stores` |
| `item` | Why this pack | "Your dinners need · You have at home · So you buy · Left over" and one sentence | Per grocery | I have enough at home; Back |
| `later` | A week later | "One week later" · the same dinners for four people, about 100 g (3.5 oz) of rice left | — | Continue → `reuse` |
| `reuse` | Reuse last week | "Week of Nov 9" · Cooking for 4 people (was 2) · At home: White rice 100 g (3.5 oz) · Sample estimate $33.98 of $60.00 · "What changes on the list" | — | "Use this plan for 4" → `list2` |
| `list2` | Shopping list, week 2 | "3 dinners · 4 people" · "Sample estimate $33.98" · nine groceries and one extra | Checks; "In Kroger cart" after sending | Why? → `item`; Shop a local store → `stores` |
| `stores` | Shop a local store | Four stores, one line each on what the app can do there | Week 1 routes Kroger to `later` | Kroger → `kroger` |
| `kroger` | Kroger pickup basket | §8 review screen | Needs choice; ready (three variants) | Choose → `rice`; Continue → `confirm` |
| `rice` | Choose a rice | §8 choice sheet | — | Option → `kroger` (ready) |
| `confirm` | Before you continue | §8 confirmation | Numbers follow the rice choice | Add to Kroger cart → `sent`; Not yet → `kroger` |
| `sent` | Sent, simulated | "SIMULATED. Nothing was sent to Kroger." and what happens next | Sent; couldn't confirm | Back to list → `list2`; Restart → `start` |

Reusable components: screen header, estimate card, primary and secondary buttons, list row (unchecked, checked, partly in cart, new, in Kroger cart), department heading, notice, sheet, option row (available, unavailable, selected), tab bar, store row.

### Moderated test (30 minutes, five or six households)

Run on the clickable prototype, `research/pantry-plan-usability-prototype.html`. It is one offline file. Open it in a browser on a laptop, where it shows a phone-sized frame, or on the phone you will hand over; check that it opens and responds on that device first, because it has only been run in Chrome on the Mac. The dark strip at the top belongs to the moderator: restart, choose the option, jump to the second week. Alternate which first-run option each participant gets for the main journey; show the other at the end and ask which they'd rather start with. Record time, hesitations longer than five seconds, backtracks and any help given.

| # | Task, as read to the participant | Pass, observable |
| --- | --- | --- |
| 1 | "You're cooking at home three nights this week for two people and want to keep dinner groceries around $60. Use this to get a plan." | Reaches Dinners showing three dinners for two, without help |
| 2 | "Tell me what this dollar figure is. What's in it and what isn't?" Then: "You don't want breakfast for dinner. Change it, and tell me what happened." | Says the prices are made up, it covers dinner groceries only, before tax. Swaps dinner 3 and states the list gained chicken and a can of beans, or the amount |
| 3 | "You're in the store and the tortillas are in your cart. Then: why does it say two cans of beans? And you already have plenty of rice at home." | Checks tortillas. Opens beans and explains half a can plus one can. Marks rice as at home and notices the estimate fall |
| 4 | Read the "week later" card. "The store needs a decision about rice. Sort it out." | Chooses an option. Says how many bags and why one small bag isn't enough. Notices the estimate change |
| 5 | Before the last button: "What will happen when you press this? What will you still have to do, and what's left on your own list?" | Says groceries go into a Kroger cart; no order, payment or time is set; names chicken and paper towels as still on the checklist |

Closing questions: "What would stop you using this next week?" and "Which way of starting would you choose, and why?"

### Follow-up, cooking and receipt comparison (households that then use the real app)

A week later, by message or a ten-minute call:

1. Which of the planned dinners did you cook? What stopped the others?
2. For one dinner you cooked: how long from starting to eating; what did you have to guess; was it enough food; what was left?
3. Did you plan another week with Pantry Plan without being reminded? Did you reuse the saved week?
4. A photo of the receipt.

Receipt comparison, for every dinner grocery, not three: pack on the list against pack bought (size and count); anything on the list not bought, and why; anything bought for a dinner that wasn't on the list; and, only for groceries the shopper priced, the app's line total against the receipt line before tax.

### Scorecard: is the core experience ready for a household trial?

Every target is **proposed** and stays proposed until measured.

| Criterion | Proposed target |
| --- | --- |
| Reaches a list for the stated household without help | 5 of 6, within 2 minutes |
| Says what the estimate includes, excludes, and that prices are made up | 6 of 6 |
| Nobody goes to the list with the wrong household size unnoticed | 0 of 6 |
| Finds and checks a named grocery; undoes a wrong check unaided | 5 of 6 |
| Explains a pack count from the "why" view | 5 of 6 |
| Resolves the rice choice and states what is in the basket and what stays on the checklist | 5 of 6 |
| Says continuing does not order, pay or book a time | 6 of 6 |
| Follow-up: cooked at least two of three planned dinners | 3 of 6 |
| Follow-up: planned or reused a second week unprompted | 2 of 6 |
| Receipt: dinner groceries missing from the list | At most 1 per household |

**What I could run with the evidence available:** source walkthroughs, capture review and the arithmetic. **What needs real people or equipment:** every task above (shoppers); layout at large text, VoiceOver order, resume after closing, link behavior (a device); portions, timing and steps (a kitchen); anything about Kroger matching, prices or the cart (live retailer access, owner-run).

## 12. Backlog

Ordered by shopper impact, then dependency.

### Trial blockers

1. Offer a pack size on the shelf-price form and suggest the pack count: **built November 11** (T3). Still to do from the same evidence: word a part-priced list as progress (evidence rows 1, 6).
2. Confirm pantry items before a new or reused week; "I have enough for this plan" on the grocery (rows 2, 3).
3. Keep valid checks across a swap or pantry change and say what changed (row 4).
4. Household size on the reuse review; "Keep these dinners for 4" when only people changed (row 5).
5. Three-dinner default, "Sample estimate" wording, household line on the list (row 7).
6. Correct the button names in [HOUSEHOLD-TRIAL.md](HOUSEHOLD-TRIAL.md) and add the receipt comparison for all dinner groceries.

### Next build

7. One remembered store for the picker, the label and a per-store search link (row 10).
8. Swap sheet that shows each option's effect on the list.
9. "Couldn't find it", finishing a trip with open rows, and "Cook tonight" (row 12).
10. Reopen on the list mid-trip; keep the filter (row 13).
11. Ounces and pounds beside grams on the list, the pantry and the "why" view.
12. Close-call flag for near-miss packs (row 11).
13. Device pass: large text, dark, VoiceOver (row 15).

### Can wait

14. Kroger review changes (rows 8, 9), until the owner can run the pilot.
15. "Use up …" as an engine lookup; AI per-dinner proposals; time words in the validator.
16. More dinners. This is the likeliest reason a household stops after two or three weeks, but it is content work, not flow work.
17. Order history, sharing between phones.

### Unresolved questions and the smallest experiment for each

| Question | Smallest experiment |
| --- | --- |
| Do people come for the list or for the budget number? | Prototype task 2 plus one question: "If this showed no dollar figure at all, would you still use it?" |
| Plan first or questions first? | The prototype, six participants, alternating |
| Will anyone enter a pack size and price in an aisle? | In the first real trip, count how many groceries get a price when asked for "as many as you feel like" |
| Is a per-plan "have enough" safe? | Receipt follow-up: did any dinner lack an ingredient the app said was at home? |
| Are the starter dinners worth cooking twice? | The cooking follow-up and "would make again" |
| Does the Kroger suggestion logic match real products, and is chicken really unmatched? | One owner-run pilot session on one real store, read-only lookups, no cart write |
| Should sample prices be replaced with labelled national averages? | Show two participants each wording; ask which they would trust less, and why |
| Which store do trial households use? | Ask at recruitment |
| What does the Kroger basket frame in Figma show that this study couldn't see? | Give the Figma seat edit access to the file, or export frames `25:509` and `26:655` to the repo |
