# BUILD-006 — plan, review, shop, reuse

November 5, 2026. Implementation of the local native iPhone flow from [FLOW-006](FLOW-006.md), based on [grocery flow research](research/GROCERY-FLOWS-2026-11-04.md). Codex led and implemented Plan, Pantry, Shop, model changes and verification. Claude Code implemented the Saved reuse interface and its navigation after Codex sent the assignment through computer sharing to the Pantry Plan Code session in Claude Desktop.

- **Plan:** Enter household size, dinner count and a dinner ingredient budget on the first screen. Pantry entry is optional. Existing plans stay visible on return. Dinner rows open scaled ingredients and servings; samples and AI adaptations stay labeled unvalidated. Swap and undo are separate actions. No cooking steps or per-dinner cost estimates are invented.
- **Pantry:** The Plan shortcut shows only ingredients needed by this plan, with editable on-hand amounts and what still needs to be bought. The Pantry tab retains the full catalog. Checking off shopping items does not change pantry stock.
- **Shop:** Purchase lines are grouped by grocery department and keep their existing check identity. A separate info button shows dinner usage, quantities, what pantry covers, package size, leftovers and the price source. Copy and the iOS share sheet include checked and unchecked rows, retain unknown prices and package sizes, and say whether prices are fictional or recorded. A stale plan or invalid pantry amount blocks copy and share until corrected. Sharing does not submit an order.
- **Saved:** Open a saved week and choose **Reuse this plan**. The review uses the saved dinner order and today's household, pantry, budget and prices. Reuse is based on current allowed recipes; an unavailable or AI-adapted dinner needs an explicit replacement. Applying replaces the current plan and clears its checks, then returns to Plan. The saved snapshot stays intact. The preview uses the existing package and budget calculations. There is no backup or storage format change.

The Summer Fruit Table design and Plan, Shop, Pantry and Saved tabs carry through. Store checkout and actual order retrieval still require an approved retailer connection. The Order History page is unchanged. Recipe favorites, extras, and a cooking mode were not part of this build.

## Verification

- Host Swift tests: 88 passed, 1 existing gateway test skipped because no gateway was run, no failures. New coverage checks saved plan repricing and scaling against current inputs, stale review rejection, explicit replacements, unchanged snapshots, and grouped list export with incomplete prices.
- Xcode Debug build succeeded for the generic iOS Simulator destination, at two jobs, with no simulator boot. Output: `ios/build/DerivedData/Build/Products/Debug-iphonesimulator/PantryPlan.app`.
- The initial build ran without a server, live retailer request, paid app inference, or simulator. The subsequent authorized simulator trial is recorded below.
- Fresh Impeccable source review caught missing shopping context on dinner detail, explicit cross-tab actions that could land on an old detail, and a short price-source hit area. Fixed all three in source. The rendered finish disposition is **recapture**, deferred while the simulator is off.
- Fresh ordinary-extension comparison confirmed the existing palette, action pair, type, flat regions and marks. The dinner detail mark was corrected to berry. The design system files are unchanged; the older component note in DESIGN.md still predates dinner detail. The native surface brief records the implemented route.

## Simulator trial

An isolated iPhone 17e on iOS 26.4.1 ran the compiled app with fresh data in light appearance. Planning three dinners for two on a $60 demo budget produced an $18.22 basket. Entering 150 g of rice in Pantry covered the plan's rice requirement and brought the estimate to $16.23. Swapping in lentil soup brought the estimate to $22.49 and showed carrots under Produce. Carrot detail showed 100 g required for the soup and 807 g left from a 907 g demo package.

Checked off carrots, observed the Copied state, and opened and dismissed the native share sheet. Saved the two-person week with its checked item. After changing the household to four, reuse previewed and applied the same three dinners at $24.48. The saved snapshot retained the original $22.49 and its checked item. The explicit shopping action opened the list despite a previously open ingredient detail, and the current checklist showed zero checked items.

Captured [setup](.impeccable/review/build006-native/setup-light.png), [Shop](.impeccable/review/build006-native/shop-light.png) and [reuse preview](.impeccable/review/build006-native/reuse-light.png). This was a demo-price trial. Actual checkout prices, physical-device behavior, dark appearance, large text and VoiceOver were outside this run.

## Pricing follow-up

Shop now opens **Price this list**, which shows the current groceries by department, how much to buy after pantry use, and how many items have a recorded price. The ingredient detail can open the same editor directly. It separates the amount the plan needs from the size and shelf price of one whole package. Users can record a package while exploring demo prices and select **My recorded** when ready. The existing recorded-price calculations keep any unpriced items out of the known subtotal and mark the total incomplete.

Verified on the trial simulator with a fictional carrot price of $1.20 per 100 g package. For the 200 g needed, Shop showed two packages and $2.40 known, with 11 of 12 prices missing. The entered price survived an app relaunch, and the filled editor kept the package size and price labels visible.

## Cooking follow-up

Dinner details include cooking steps for egg fried rice, black bean and cheese quesadillas, and lentil, carrot, and tomato soup. The simulator showed all three guides attached to the correct meals. The shortcut scrolled to the numbered steps, and the quesadilla ingredients displayed one can of beans. The app's versions have not been cooked in a kitchen trial.

## Simpler Plan and Shop

Plan puts the dinner list and **Review shopping list** together. **Week options** (the ellipsis) holds editing, AI suggestions, basket details, saving and starting over. **Swap** lives in each dinner's detail, with undo on Plan. These controls are available when needed without taking up space between the meals and the shopping button.

Shop puts the price summary and pickup count directly above the checklist. **Price this list** opens the editor, and the iOS Share sheet is the entry point for copying or sharing. Demo pricing is identified once in the summary. Incomplete totals and over-budget warnings remain visible.

The Xcode build succeeded. The isolated iPhone 17e rendered [the simplified Plan](.impeccable/review/build006-native/simplified-plan.png) with trial pricing. Device Hub did not pass taps to the app during this pass, so the new menu routes and Shop layout still need an interactive check. The simulator was shut down.

The next first-launch pass uses **Plan dinners** as the title and removes the second heading. The setup fields lead to **Plan my dinners**, with the price source and editor link directly below and the pantry entry marked optional. The generic Xcode build passed. The simulator stayed off, so the revised layout has yet to be checked on screen.

## Record several prices in one pass

In Shop, **Price this list → Record missing prices** opens the first item without a recorded price. **Save and continue** and **Skip without saving** move forward in the list's department order. The last item returns to the list after saving. Skipped and size-only entries still count as missing prices. The single-item editor remains available from each row. The price mode remains the shopper's choice, with fictional demo values kept separate from recorded shelf prices.

Price edits now update the price book only after the file write succeeds. A host regression test blocks the first write, then verifies that a later successful save does not persist the failed entry. The generic Xcode build passed. The Mac host suite ran 90 tests with one existing gateway test skipped and zero failures. The simulator stayed off, so screen layout and in-app navigation still need a device check.

## Package weights from the label

The shared price editor lets shoppers choose **g**, **oz**, or **lb** for items sold by weight. Ounces and pounds accept decimals and preview the equivalent in grams before saving. The app rounds to the nearest whole gram for package counts. Existing saved prices open in grams, and count and volume fields keep their existing units. The conversion factors come from [NIST Handbook 44, Appendix C](https://nvlpubs.nist.gov/nistpubs/hb/2026/NIST.HB.44-2026.pdf).

The generic Xcode build passed. The Mac suite passed 91 tests with one existing gateway test skipped. The new tests cover invalid weights, count and volume handling, and a saved 1 lb rice price yielding two packages for a 600 g plan. The simulator stayed off, so the unit picker still needs an on-screen check.

## Price groceries by pack count

**Shop → Price this list** and each grocery's detail screen now open a form for **Number of packs** and **Price per pack**. The form shows the item total as you type. Shop and its shared list use those entries once you save the first price, with unpriced items marked separately. Pack prices belong to the current iPhone shopping list and apply while the amount needed matches.

The final Xcode build passed. The Mac suite passed 94 tests with one gateway test skipped, including pack math, price reload, edits after quantity changes, and the shared subtotal. The simulator stayed off.
