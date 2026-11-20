# Pantry Plan study: Figma frame and interaction map

November 11, 2026. For Codex, to build editable frames that match [pantry-plan-usability-prototype.html](pantry-plan-usability-prototype.html). Study: [PANTRY-PLAN-DESIGN-STUDY.md](../PANTRY-PLAN-DESIGN-STUDY.md).

**Status.** Nothing was created in Figma. The connector in this session has a View seat and was refused on file `5uk9aO3MvXRHTuHz7YQ3a3`. Build these on a **new page** named `Study · Nov 11 usability flow`. Do not edit, move or rename anything on the existing pages, including frames `25:509` and `26:655`.

**Source of truth for copy.** The HTML file. Every screen is a `<section class="screen" id="…">` with its text in plain HTML; grocery rows carry their numbers in `data-` attributes. The quoted copy in the Frames table and every tap in the last table of this file were checked against the running prototype on November 11 (see "Checks run"). If the two ever differ, the HTML wins.

**Open any state.** Append a query to the file's address, for example `?screen=list1&swapped=1&check=w1.tortillas.1,w1.black-beans.1&mod=0&theme=light`. `mod=0` hides the moderator strip. `theme=dark` or `light` forces appearance. `?selftest=1` runs the built-in checks (87 passed on November 11).

## Frame setup

- Frame 390 × 844. Side margins 16. Vertical gap between blocks 10.
- Type: headings SF Pro Rounded Bold (H1 30, H2 20, estimate figure 34). Body SF Pro 17. Secondary 16. Hints 15. Button label 18 Semibold. Tab label 13 Semibold.
- Card: radius 14, padding 14. Buttons: height 54, radius 12. Grocery row: minimum height 66, check circle 32, "Why?" column 60 wide with a hairline on its left. Text buttons: minimum 48 tall.
- Colors, light / dark, from `ios/PantryPlan/Views/Theme.swift`:20-41. No green.

| Token | Light | Dark |
| --- | --- | --- |
| canvas | `#FAF8F2` | `#141823` |
| surface | `#EFEBE1` | `#252B39` |
| hairline | `#D9D4C8` | `#424A5A` |
| ink | `#1E2430` | `#F0EDF0` |
| ink secondary | `#53596A` | `#BEC4D3` |
| action (text, icons) | `#283D63` | `#ADC5FF` |
| action fill (primary button) | `#283D63` | `#5775A5` |
| action soft (secondary button) | `#E5EAF3` | `#25334D` |
| caution / tint | `#8A5100` / `#FFF3D6` | `#F2C35F` / `#342810` |
| danger / tint | `#B3261E` / `#FCEBE9` | `#FF8F85` / `#3A1814` |

## Components

`Study/Estimate card` (label, figure, line, note) · `Study/Button` (primary, primary disabled, secondary, text) · `Study/Grocery row` (unchecked, checked, 1 of 2 in cart, in Kroger cart, extra with no price) · `Study/Dinner row` · `Study/Option row` (available, unavailable; trailing price, chevron or "Choose" pill) · `Study/Basket row` · `Study/Key-value row` · `Study/Notice` (caution, simulated) · `Study/Chip` (sample store data, sample recipe) · `Study/Prototype note` (dashed outline) · `Study/Filter` (Left to buy, All) · `Study/Stepper` · `Study/Money field` · `Study/Nav bar` (back label, centered title) · `Study/Tab bar` (Dinners, Shopping list, More) · `Study/Toast` (message, optional Undo).

## Frames

Name each frame `Study / <id> / <state>`. Dark versions: `plan`, `list1`, `kroger`.

| id | State and query | Visible copy (key lines) | Taps → destination |
| --- | --- | --- | --- |
| `start` | `screen=start` | "Pantry Plan" · "Usability prototype. Sample data only. Prices are made up. Nothing is saved or sent." · "For the moderator" · "Option A · Plan first" · "Option B · Three questions first" | Option A → `plan` · Option B → `setup` |
| `setup` | Option B: `screen=setup&variant=B` | "Three quick questions" · "You can change any of these later." · "How many people are eating?" 2 · "How many dinners this week?" 3 · "Dinner grocery budget" (empty, placeholder 60) · "For dinner ingredients, before tax. Leave it blank if you're not sure." · "Make my plan" · "Pantry and store come later, on your shopping list." | Make my plan → `plan` · Back → `start` |
| `setup` | From Change: `screen=setup&from=plan` | "Change setup" · "Your plan updates when you tap Done." · budget 60 · "Done" | Done → `plan` |
| `plan` | Option A: `screen=plan` | "Dinners" · "A starter plan for this week. Change anything." · "3 dinners for 2 people" · "Change" · "Sample estimate" · "$18.22" · "of your $60.00 dinner budget · before tax" · "Made-up sample prices, not your store's. Add shelf prices on your list to make this real." · "Shopping list · 8 groceries" · "This week" · "Tap a dinner to cook it or swap it." · 1 Egg fried rice with vegetables · 2 Black bean & cheese quesadillas · 3 Egg & salsa breakfast wraps | Change → `setup` · button → `list1` · a dinner → `dinner` · tabs |
| `plan` | Option B: `screen=plan&variant=B&budget=60` | Same without the starter-plan line: "of your $60.00 dinner budget · before tax" | as above |
| `plan` | Option B, budget left blank: `screen=plan&variant=B` | "No dinner budget set · before tax" | as above |
| `plan` | After swap: `screen=plan&swapped=1` | "$26.10" · "Shopping list · 9 groceries" · notice "Dinner 3 is now Chicken & black bean rice bowls. Your list gained chicken breast and 1 more can of black beans (+$7.88)." · "Undo swap" · dinner 3 "Chicken & black bean rice bowls" | Undo swap → `plan` (starter) |
| `plan` | Week 2: `screen=plan&week=2` | "3 dinners for 4 people" · "$33.98" · "Shopping list · 9 groceries" | button → `list2` |
| `dinner` | `screen=dinner&dinner=1` · `screen=dinner&dinner=2` · `screen=dinner&dinner=3` · `screen=dinner&dinner=3&swapped=1` | Title Dinner 1, 2 or 3 · dinner name · "2 servings" · "Sample recipe, not kitchen-tested" · "Swap this dinner" (dinner 3 only; "Undo swap" after the swap) · "Ingredients" with amounts · "Cooking steps" | Swap this dinner → `swap` · Back → `plan` |
| `swap` | `screen=swap` | "Swap dinner 3" · "Instead of Egg & salsa breakfast wraps. Each choice shows what it does to your list." · six options with effects: rice bowls "+$7.88 · adds chicken breast and 1 more can of black beans"; chili "+$9.36, and chili seasoning has no sample price · adds 5 groceries"; fried rice again "+$0.00 · the same packs cover a second night"; pasta "+$8.77 · adds ground turkey, pasta and marinara sauce"; quesadillas again "+$0.00 · the same packs cover a second night"; lentil soup "+$6.26 · adds lentils, carrots, onions and diced tomatoes" | First option → `plan` (after swap) · others: toast, not wired · Cancel → `dinner` |
| `list1` | Starter: `screen=list1` | "Shopping list" · "3 dinners · 2 people" · "Sample estimate" · "$18.22" · "8 dinner groceries · made-up sample prices, not your store's · before tax" · "Not counted: Paper towels (extra, no price yet)." · "0 of 9 picked up" · "Left to buy" / "All" · departments and rows (table below) · "Extra groceries" · Paper towels, 1 pack, "No price yet" · "Extras aren't part of the dinner estimate." · "Shop a local store" | row → check, with toast "… picked up · Undo" · Why? → `item` · Shop a local store → `stores` · tabs |
| `list1` | After swap, two checked earlier: `screen=list1&swapped=1&check=w1.tortillas.1,w1.black-beans.1` | "$26.10" · "9 dinner groceries" · notice "Your list changed after the swap. New: Chicken breast. Black beans: now 2 cans, and you have 1 in your cart." with "OK" · "1 of 10 picked up" · beans row note "1 of 2 in your cart · pick up 1 more" | OK dismisses the notice |
| `list1` | Rice at home: `screen=list1&swapped=1&home=rice` | "$24.11" · "8 dinner groceries" · section "At home, not buying" · "White rice" · "You said you have enough at home." · "Undo" | Undo → rice returns |
| `item` | `screen=item&item=w1.black-beans.1`; after swap `screen=item&swapped=1&item=w1.black-beans.2`; week 2 rice `screen=item&week=2&item=w2.rice.1` | "Why this pack" · name · department · "Why 2 cans?" · "Your dinners need" 1½ cans · the dinners that use it · "You have at home" None · "So you buy" 2 cans · 15.5 oz (439 g) each · "Left over" ½ can · "Stores sell whole cans, so 1½ rounds up to 2." · "Sample price" · "$0.89 each · $1.78 for 2" · "Made-up sample price, not your store's." · "Use my shelf price" · "I have enough at home" (week 1 only) · "Back to list" | I have enough at home → list, grocery moves to "At home" · Use my shelf price: toast, not wired · Back → list |
| `more` | `screen=more` | "More" · Pantry · Saved weeks, "Week of Nov 9 · use it again" · Settings | Saved weeks → `later` · others: toast |
| `later` | `screen=later` | "Scenario card · read aloud" · "One week later" · "You saved last week's dinners: Egg fried rice with vegetables, Black bean & cheese quesadillas, and Chicken & black bean rice bowls." · "This week you want the same dinners for four people. You have about 100 g (3.5 oz) of rice left at home." · "Continue" | Continue → `reuse` |
| `reuse` | `screen=reuse` | "Reuse last week" · "Week of Nov 9" · "Saved for 2 people · 3 dinners" · "Today": Cooking for 4 people (was 2) · At home: White rice 100 g (3.5 oz) · Sample estimate $33.98 of $60.00 · "What changes on the list": Chicken breast: 2 trays (was 1) · Black beans: 3 cans (was 2) · White rice: 1 bag covers the 500 g you still need · Everything else: same packs as last week · notice "Using this plan replaces your current dinners and clears last week's check marks. The saved week stays as it was." · "Use this plan for 4" | Use this plan for 4 → `list2` · Cancel → back |
| `list2` | `screen=list2&week=2`; after sending `screen=list2&week=2&rice=a&sent=1` | "3 dinners · 4 people" · "$33.98" · "9 dinner groceries" · "0 of 10 picked up". After sending: "In your Kroger cart: 8 groceries. Still to buy yourself: Chicken breast, Paper towels." and eight rows tagged "In Kroger cart" | Why? → `item` · Shop a local store → `stores` |
| `stores` | `screen=stores&week=2` | "Shop a local store" · "Where are you shopping?" · "What Pantry Plan can do depends on the store." · Kroger "Review a pickup basket here, then finish at Kroger." · Walmart "Opens Walmart. Pantry Plan can't fill a Walmart cart, so keep your checklist open." · Sam's Club "Opens Sam's Club, where you need a membership. Keep your checklist open." · Harps "Opens Harps online shopping. Keep your checklist open." · "Your shopping list stays in Pantry Plan whichever store you choose." | Kroger → `kroger` in week 2, → `later` in week 1 · other stores: toast "Simulated: this would open …" |
| `kroger` | Needs choice: `screen=kroger&week=2` | "Kroger pickup basket" · "Sample store data. Not real Kroger prices." · "Example Kroger · sample store" · "Change store" · "Pickup estimate so far" · "$20.31" · "7 of 9 dinner groceries · checked 2:14 PM · before tax and fees" · "White rice and chicken breast aren't included yet." · "Needs your choice (1)" · White rice "Buy 500 g (17.6 oz). We couldn't pick a bag for you." "Choose" · "Ready to send (7)" rows (table below) · "Staying on your checklist (2)" · Chicken breast "Sold by weight at this store, so there's no fixed pack to send." · Paper towels "Extra grocery. Extras aren't sent to stores." · disabled button "Choose a rice to continue" | Choose → `rice` · Change store → `stores` |
| `kroger` | Ready, by rice choice: `screen=kroger&week=2&rice=a` · `screen=kroger&week=2&rice=b` · `screen=kroger&week=2&rice=keep` | a: "Pickup estimate" "$22.80" "8 of 9 dinner groceries" "Ready to send (8)" "Continue to Kroger · 8 groceries". b: "$23.09", 8. keep: "$20.31", "Ready to send (7)", "Staying on your checklist (3)", "Continue to Kroger · 7 groceries" | Continue → `confirm` · Change (rice row) → `rice` |
| `rice` | `screen=rice&week=2` | "Choose a rice" · "White rice" · "Your dinners need 600 g. You have 100 g at home. Buy 500 g (17.6 oz)." · "1 bag · 32 oz" $2.49 "covers it, about 14 oz left" "Estimate becomes $22.80" · "2 bags · 16 oz each" $2.78 "$1.39 each · covers it, about 14 oz left" "Estimate becomes $23.09" · unavailable "1 bag · 16 oz" $1.39 "1.6 oz short for two rice dinners" · "Keep rice on my checklist" "Buy it in the store yourself. Estimate stays $20.31" · "Search Kroger for another rice" | an option → `kroger` (ready) · search: toast, not wired · Cancel → `kroger` |
| `confirm` | `screen=confirm&week=2&rice=a` | "Before you continue" · "Add 8 groceries to your Kroger cart?" · "Adds 10 packs to whatever is already in your Kroger cart." · "Does not place an order, pay, or pick a pickup time. You do that at Kroger." · "Kroger's cart shows the real prices. Ours is an estimate from a few minutes ago." · "Choose Example Kroger as your pickup store there. Pantry Plan can't set it for you." · "Staying on your Pantry Plan checklist: Chicken breast, Paper towels." · "Simulated in this prototype. Nothing will be sent to Kroger." · "Add to Kroger cart" · "Not yet" | Add to Kroger cart → `sent` · Not yet → `kroger` |
| `sent` | `screen=sent&week=2&rice=a&sent=1`; couldn't confirm: `screen=sent&week=2&rice=a&sent=1&unsure=1` | "SIMULATED. Nothing was sent to Kroger." · "Sent to your Kroger cart" · "2:16 PM · 8 groceries · Example Kroger" · "What happens next": open the cart and check the 8 groceries; choose Example Kroger and a pickup time; pay at Kroger, which places the order · "Pantry Plan can't see your Kroger cart or your order." · "Still on your checklist (2)" · "Back to shopping list". Couldn't confirm: "We couldn't confirm this reached Kroger" · "Look at your Kroger cart before trying again. Sending again would add everything twice." · "I checked: they're there" · "I checked: they're not there" | Back to shopping list → `list2` · not there → `confirm` · Restart → `start` |

## Sample data

Week 1 rows are for two people; week 2 for four with 100 g of rice at home. Prices are made up.

| Grocery | Starter plan | After swap | Week 2 |
| --- | --- | --- | --- |
| Chicken breast | — | 1 tray · 1.5 lb · $6.99 | 2 trays · 1.5 lb each · $13.98 |
| Eggs | 1 dozen · $2.49 | 1 dozen · $2.49 | 1 dozen · $2.49 |
| Shredded cheese | 1 bag · 16 oz · $4.29 | same | same |
| Black beans | 1 can · $0.89 | 2 cans · $1.78 | 3 cans · $2.67 |
| Flour tortillas | 1 pack of 10 · $2.79 | same | same |
| Salsa | 1 jar · 16 oz · $2.49 | same | same |
| Soy sauce | 1 bottle · 10 fl oz · $1.99 | same | same |
| White rice | 1 bag · 2 lb · $1.99 | same | same |
| Frozen mixed vegetables | 1 bag · 12 oz · $1.29 | same | same |
| **Sample estimate** | **$18.22**, 8 groceries | **$26.10**, 9 | **$33.98**, 9 |

Kroger basket, week 2, sample store data: Eggs $2.79 · Shredded cheese $4.49 · Black beans 3 × $1.19 = $3.57 · Flour tortillas $2.99 · Salsa $2.69 · Soy sauce $2.29 · Frozen mixed vegetables $1.49. Seven groceries, nine packs, **$20.31**. With one 32 oz bag of rice: eight groceries, ten packs, **$22.80**. With two 16 oz bags: eleven packs, **$23.09**.

## Simulated or not wired

- The Kroger basket, its prices and the send are simulated. Nothing leaves the file.
- Walmart, Sam's Club and Harps rows, "Open Kroger cart", "Use my shelf price", "Search Kroger for another rice", Pantry and Settings show a short message only.
- Only dinner 3 can be swapped, only to rice bowls, only in week 1.
- People and dinner steppers move, but the plan stays the sample plan; a prototype note says so.

## Where the prototype differs from today's app

| Area | Today's app | Prototype |
| --- | --- | --- |
| First run | "5 dinners for 2 people", Plan dinners, fields behind Change setup | Option A opens on a three-dinner plan; Option B asks three questions first |
| Dollar figure | "$18.22 of $60.00 budget", link "Demo prices, fictional" | "Sample estimate" card |
| Budget | Always set, default $60 | Option B may leave it blank |
| Swap | Menu of dinner names | Sheet showing each option's effect on the list |
| List row | "1 × 907 g bag", ⓘ button | "1 bag · 2 lb", "Why?" button |
| Filter | "Hide picked up" after the first check | "Left to buy · All", always visible |
| Undo | Tap the row again | Also a five-second Undo message |
| Pantry | Gram field under Week options or More | "I have enough at home" on the grocery |
| After a swap | Changed rows are silently unchecked | Notice and "1 of 2 in your cart" |
| Grocery detail | "For this plan", "What to buy", "Dinners that use it", Add price | One "Why 2 cans?" card; no price entry |
| Reuse | More → Saved weeks → week → Reuse this plan; household read from settings | Scenario card, then a review listing what changes |
| Stores | Picker that opens on Kroger, one link, one sentence | Four stores, each with what the app can do there |
| Kroger basket | Debug build on the simulator only: ZIP, suggestions, every grocery matched, Kroger sign-in, five-minute expiry | Sample basket with "needs your choice", "ready" and "staying on your checklist"; no ZIP, sign-in or expiry |
| Units | Grams and millilitres | Ounces and pounds, grams in brackets |
| Arithmetic | — | Same engine rules and sample prices; totals match |
| Left out | — | Price screens, saved-week list, settings, AI, order history, sharing, adding extras, "Cook a dinner" bar |

Study proposals that are **not** in the prototype, so a session cannot test them: entering a shelf pack size and price; "Couldn't find it" on a row; the close-call flag for near-miss packs; the "Still have these?" pantry confirmation; a people control on the reuse review; "Cook tonight" from a finished list; reopening on the list mid-trip; any AI entry.

## Checks run on November 11

- **Arithmetic.** The grocery rows were generated from a re-derivation of the engine rules and the sample catalog, and the generator refuses to write unless the three lists come to $18.22, $26.10 and $33.98. Every displayed total is added up from the rows' `data-cents`, and a separate script confirmed each row's printed price equals its `data-cents`. Kroger basket: seven rows sum to $20.31 and nine packs; plus $2.49 gives $22.80 and ten packs; plus $2.78 gives $23.09 and eleven packs.
- **Built-in checks.** `?selftest=1` walks both first-run options, the swap, check carry-over, rice at home, the week-two reuse and every rice choice through to the simulated send: 87 checks, 0 failed.
- **This map.** A script opened each of the 33 states in the Frames table and found all 178 quoted strings in the visible text of their state. It then performed the 78 taps in the table below and each landed on the screen shown.
- **Tap targets and handlers.** Every `data-go` names an existing screen, and every `data-act` has a handler.
- **How it was run.** Headless Chrome on the Mac, from the local file, with a throwaway profile. Nothing was served, and no simulator or gateway was started.
- **Not checked.** Safari on an iPhone, VoiceOver, accessibility text sizes, and any person using it. iOS file previews may not run scripts, so open the file once on the device you plan to use before a session; a laptop browser window is the safe fallback.

## Tap destinations, checked in the prototype

"Lands on" is the screen id after the tap. Where it equals the starting screen, the tap changed state in place or showed the message in the last column. In Figma, wire those to the matching state frame or to a toast overlay.

<!--TAPS-->
| From this state | Control | Lands on | Message shown |
| --- | --- | --- | --- |
| `screen=start` | Option A · Plan first | `plan` | — |
| `screen=start` | Option B · Three questions first | `setup` | — |
| `screen=setup&variant=B&stack=start` | Make my plan | `plan` | — |
| `screen=setup&variant=B&stack=start` | ‹ Back | `start` | — |
| `screen=setup&variant=B&stack=start` | More people | `setup` | — |
| `screen=setup&from=plan&stack=plan` | Done | `plan` | — |
| `screen=setup&from=plan&stack=plan` | ‹ Back | `plan` | — |
| `screen=plan` | Change | `setup` | — |
| `screen=plan` | Shopping list · 8 groceries | `list1` | — |
| `screen=plan` | 1 / Egg fried rice with vegetables / › | `dinner` | — |
| `screen=plan` | 2 / Black bean & cheese quesadillas / › | `dinner` | — |
| `screen=plan` | 3 / Egg & salsa breakfast wraps / › | `dinner` | — |
| `screen=plan&swapped=1` | Undo swap | `plan` | — |
| `screen=plan` | Shopping list | `list1` | — |
| `screen=plan` | More | `more` | — |
| `screen=plan&week=2` | Shopping list · 9 groceries | `list2` | — |
| `screen=plan&week=2` | Shopping list | `list2` | — |
| `screen=dinner&dinner=3&stack=plan` | Swap this dinner | `swap` | — |
| `screen=dinner&dinner=3&swapped=1&stack=plan` | Undo swap | `dinner` | — |
| `screen=dinner&dinner=1&stack=plan` | ‹ Dinners | `plan` | — |
| `screen=swap&stack=plan,dinner` | Chicken & black bean rice bowls / +$7.88 · adds chicken breast and 1 more can of black beans / › | `plan` | — |
| `screen=swap&stack=plan,dinner` | Turkey & kidney bean chili / +$9.36, and chili seasoning has no sample price · adds 5 groceries | `swap` | Only Chicken & black bean rice bowls is wired in this prototype. |
| `screen=swap&stack=plan,dinner` | Cancel | `dinner` | — |
| `screen=list1` | Flour tortillas / 1 pack of 10 / $2.79 | `list1` | Flour tortillas picked up |
| `screen=list1` | Why? Black beans | `item` | — |
| `screen=list1` | Left to buy | `list1` | — |
| `screen=list1` | Paper towels / 1 pack / No price yet | `list1` | Paper towels picked up |
| `screen=list1` | Shop a local store | `stores` | — |
| `screen=list1&swapped=1` | OK | `list1` | — |
| `screen=list1&home=rice` | Undo | `list1` | — |
| `screen=list1` | Dinners | `plan` | — |
| `screen=list1` | More | `more` | — |
| `screen=item&item=w1.rice.1&stack=list1` | I have enough at home | `list1` | White rice moved to 'At home'. The estimate is now $16.23. |
| `screen=item&item=w1.rice.1&stack=list1` | ‹ List | `list1` | — |
| `screen=item&item=w1.rice.1&stack=list1` | Use my shelf price | `item` | Entering a shelf price isn't part of this prototype. |
| `screen=item&item=w1.rice.1&stack=list1` | Back to list | `list1` | — |
| `screen=more` | Saved weeks / Week of Nov 9 · use it again / › | `later` | — |
| `screen=more` | Pantry / What you have at home | `more` | The pantry screen isn't part of this prototype. Open a grocery and use 'I have enough at home'. |
| `screen=more` | Dinners | `plan` | — |
| `screen=later&stack=more` | Continue | `reuse` | — |
| `screen=later&stack=more` | ‹ Back | `more` | — |
| `screen=reuse&stack=later` | Use this plan for 4 | `list2` | Now planning for 4 people. Last week's check marks were cleared. |
| `screen=reuse&stack=later` | Cancel | `later` | — |
| `screen=list2&week=2` | Why? White rice | `item` | — |
| `screen=list2&week=2` | Eggs / 1 dozen / $2.49 | `list2` | Eggs picked up |
| `screen=list2&week=2` | Shop a local store | `stores` | — |
| `screen=list2&week=2` | Dinners | `plan` | — |
| `screen=stores&stack=list1` | Kroger / Review a pickup basket here, then finish at Kroger. / › | `later` | — |
| `screen=stores&week=2&stack=list2` | Kroger / Review a pickup basket here, then finish at Kroger. / › | `kroger` | — |
| `screen=stores&week=2&stack=list2` | Walmart / Opens Walmart. Pantry Plan can't fill a Walmart cart, so keep your checklist open. | `stores` | Simulated: this would open Walmart. Your checklist stays in Pantry Plan. |
| `screen=stores&week=2&stack=list2` | Sam's Club / Opens Sam's Club, where you need a membership. Keep your checklist open. | `stores` | Simulated: this would open Sam's Club. Your checklist stays in Pantry Plan. |
| `screen=stores&week=2&stack=list2` | Harps / Opens Harps online shopping. Keep your checklist open. | `stores` | Simulated: this would open Harps. Your checklist stays in Pantry Plan. |
| `screen=stores&week=2&stack=list2` | ‹ List | `list2` | — |
| `screen=kroger&week=2&stack=list2,stores` | White rice / Buy 500 g (17.6 oz). We couldn't pick a bag for you. / Choose | `rice` | — |
| `screen=kroger&week=2&stack=list2,stores` | Change store | `stores` | — |
| `screen=kroger&week=2&stack=list2,stores` | Choose a rice to continue | `kroger` | — |
| `screen=kroger&week=2&stack=list2,stores` | ‹ Stores | `stores` | — |
| `screen=kroger&week=2&rice=a&stack=list2,stores` | Continue to Kroger · 8 groceries | `confirm` | — |
| `screen=kroger&week=2&rice=a&stack=list2,stores` | Change | `rice` | — |
| `screen=kroger&week=2&rice=keep&stack=list2,stores` | Change | `rice` | — |
| `screen=rice&week=2&stack=kroger` | 1 bag · 32 oz / Long Grain White Rice · covers it, about 14 oz left / Estimate becomes $22.80 / $2.49 | `kroger` | — |
| `screen=rice&week=2&stack=kroger` | 2 bags · 16 oz each / Long Grain White Rice · $1.39 each · covers it, about 14 oz left / Estimate becomes $23.09 / $2.78 | `kroger` | — |
| `screen=rice&week=2&stack=kroger` | Keep rice on my checklist / Buy it in the store yourself. Estimate stays $20.31 | `kroger` | — |
| `screen=rice&week=2&stack=kroger` | Search Kroger for another rice | `rice` | Searching the store isn't part of this prototype. |
| `screen=rice&week=2&stack=kroger` | Cancel | `kroger` | — |
| `screen=confirm&week=2&rice=a&stack=kroger` | Add to Kroger cart | `sent` | — |
| `screen=confirm&week=2&rice=a&stack=kroger` | Not yet | `kroger` | — |
| `screen=confirm&week=2&rice=a&stack=kroger` | ‹ Basket | `kroger` | — |
| `screen=sent&week=2&rice=a&sent=1` | Back to shopping list | `list2` | — |
| `screen=sent&week=2&rice=a&sent=1` | Open Kroger cart | `sent` | Simulated: this would open your Kroger cart. |
| `screen=sent&week=2&rice=a&sent=1` | Moderator: show the "couldn't confirm" state | `sent` | — |
| `screen=sent&week=2&rice=a&sent=1&unsure=1` | I checked: they're there | `sent` | — |
| `screen=sent&week=2&rice=a&sent=1&unsure=1` | I checked: they're not there | `confirm` | — |
| `screen=sent&week=2&rice=a&sent=1&unsure=1` | Open Kroger cart | `sent` | Simulated: this would open your Kroger cart. |
| `screen=sent&week=2&rice=a&sent=1` | Restart prototype | `start` | — |
| `screen=plan` | Jump to "a week later" | `later` | — |
| `screen=list1&swapped=1` | Restart | `start` | — |
| `screen=list1&swapped=1` | Start Option B | `setup` | — |
<!--/TAPS-->
