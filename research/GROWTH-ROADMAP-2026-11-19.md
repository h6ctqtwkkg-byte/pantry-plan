# Growth roadmap: everything from the brainstorm

November 19, 2026. The owner asked to do every item from the brainstorm. This file splits the work by who can do it and records the order. Status is updated as items land; PROJECT.md has the details of each build.

## Built by Claude Code in the app (no accounts or outside services)

| # | Item | Status |
|---|---|---|
| 1 | Households add their own dinners: name, groceries by package fraction, servings, optional steps. Planned, priced, swapped and cooked like the samples. | Done |
| 2 | Less waste: show what is left over after this week's packages, and prefer menus that use packages up when everything else is equal | Done: Shop names short-lived leftovers, Swap marks "Uses up", planner tie-break after cost |
| 3 | Cook once, eat twice: possible with the household's own dinners; no invented recipes are added | Covered by 1 |
| 4 | Usual rotation: favorites already lead the ready week; "Start next week" builds from them | Done (Nov 19 weekly rhythm) |
| 5 | Remember real prices from the household's own receipts (on-device text recognition; the shopper confirms each match) | Done: photo read on the phone, prices remembered with dates |
| 6 | "Went up since you last recorded it", using only prices the household recorded | Done |
| 7 | Siri / Shortcuts: "What's for dinner tonight?" (App Intents, in the main app, no new entitlements) | Done |
| 8 | Local success measure: weeks shopped from the list, kept on the phone only | Done: Saved weeks and help, "Your weeks" |

## Approved by Noah and built (November 19)

| Item | Status |
|---|---|
| Home Screen and Lock Screen widget for tonight's dinner | Built (PantryPlanWidgets target). Add it from the Home Screen. |
| Lock Screen / Dynamic Island cart count while shopping | Built. Shop > "Show the cart count on the Lock Screen". |
| Apple Watch checklist | Built (PantryPlanWatch target, WatchConnectivity). Ticks on the Watch land on the phone's list. |
| Shared household list on two phones | Built over iCloud (CloudKit zone share). Needs two iPhones on different iCloud accounts to test; before TestFlight, deploy the CloudKit schema to Production in the CloudKit Console. |

## Needs Noah (accounts, applications, publishing, people)

| Item | What Noah does | What Claude Code can prepare |
|---|---|---|
| Saturday text test, Nov 28 and Dec 5 | Send and read the texts | Kit is ready: research/SATURDAY-TEXT-TEST.md |
| Real prices: Kroger developer API | Register an app at the Kroger developer site; keep keys off the phone | Research of current terms and endpoints (research doc) |
| Real prices and checkout: Instacart Developer Platform | Apply as a developer | Research and an integration sketch |
| Walmart affiliate (cart-link revenue) | Apply through Walmart's affiliate program | Draft answers |
| TestFlight with 10–20 households | App Store Connect upload and beta review (App Store submission is not authorized for Claude) | Tester guide, feedback questions |
| Content (weekly budget dinner posts or videos) | Post | Drafts, **but only after real prices exist**: example prices must not be published as real |
| Community partners (SNAP-Ed, extension, food banks, school groups) | Reach out | Draft one-page summary and email; no claims about nutrition or savings |
| App Store page and keywords | Enter in App Store Connect | Keyword list, screenshot plan, description draft |
| Business model: free core, affiliate links, small yearly plan, no ads | Decide prices | Comparison and recommendation |
| Share links that bring people to the app | Needs a public App Store link first | Wording ready to add |

## Order

1. In-app items 1, 2, 7, 5, 6, 8 (this session).
2. Research docs for prices and launch: research/LAUNCH-KIT-2026-11-19.md (done).
3. Widget, Live Activity, Watch, shared list: built after Noah's approval; device testing still to do.
4. Everything public waits for the text test and, for prices, a real price source.
