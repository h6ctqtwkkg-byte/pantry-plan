# Pantry Plan sprint backlog

The seven local work areas below are implemented for pilot review. Hardware, live partner behavior and kitchen outcomes remain to be observed.

| Priority | Work | Evidence to collect |
| --- | --- | --- |
| 1 | Make discovery visible and immediately useful offline. Support quick requests, favorites, a few results, and adding or swapping directly. | Local request and basket-delta regressions. iPhone captures for default, query, empty and accessible states. |
| 2 | Preview a full week, a cheaper week or a fresh week without rebuilding the household profile. Keep the selected dinner count and make undo restore the prior state. | Three and seven dinners, under/over/incomplete costs, confirmation and return. |
| 3 | Review all 43 existing recipes, then add complete, distinct recipes using the existing groceries. | Ingredient/process review, serving and basket checks, Walmart mapping coverage, physical cooking checklist. |
| 4 | Prioritize confirmed groceries after pickup and preserve future dinners. Surface missing packages and consequences before applying a change. | Missing item, cooked portions, one replacement, paired replacement, repeat change, original shopping list. |
| 5 | Clear the way to the list and cooking steps. Review the duplicate Plan action, checklist hierarchy, pricing and retailer state, and large-type controls. | Simulator light/dark/large type. No real cart mutation. |
| 6 | Verify the Haiku fallback and harden generated recipe review. | Fixture for offline, malformed, duplicate and cancellation paths. Live Mac pairing stays a device check. |
| 7 | Rehearse the November 28 and December 5 sessions and package evidence. | A moderator guide, simulator evidence and open device checks. |

## Follow-up from the handoff

- Add real-device checks for camera allow/deny and Photos retrieval, then compare the saved reference on device after reopening.
- Run the two tracking sessions before deciding which additional dishes to develop. Time twelve representative recipes in a kitchen before tightening the estimated time or serving labels.
- Add verified ingredient-label data before supporting allergen-based recommendations.
- Continue catalog expansion with new grocery families after checking package and retailer matches. The current batch intentionally uses existing groceries.

## November 26 roadmap execution

The fixed pilot source is `pantry-plan-pilot-2026-11-26` (`c113d41`). The roadmap changes are a separate comparison build. Build archives, test logs, and simulator evidence are under `ios/build/PilotRollout/`.

The comparison build passed Xcode’s simulator build and 224 native tests, including the local gateway test with a simulated AI provider. The simulator kept the saved week during upgrade and preserved Tuesday when replacing its dinner. The web suite passed 228 tests.

The accessibility pass checked the default layout in light mode and the largest accessibility text size in dark mode with Increase Contrast on. Dinner discovery stays near the top of Plan. Browse keeps its selection button visible and puts the estimate in an expandable section. Shop stacks the shopping routes, and Cook offers a dinner menu above the recipe. On the simulator, the Chicken filter showed matching dinners, adding a recipe from its preview updated the draft, switching shopping routes worked, and the Cook menu opened a different recipe.

The latest comparison passed 30 focused regression tests. The signed comparison export is version 1.0 (2) in `ios/build/PilotRollout/ComparisonDistribution/`. The version 1.0 (1) household pilot remains the fixed candidate.

| # | Priority | Result and remaining evidence |
| --- | --- | --- |
| 1 | Lock a pilot build | Tagged the source with the new icon, dinner finder, and food photos. Built the simulator version and exported a signed App Store Connect package for the fixed pilot. |
| 2 | Walk through Plan, Shop and Cook on iPhone | Rehearsed on a dedicated simulator. Physical VoiceOver, the camera, Photos permission recovery and device performance need a connected iPhone. |
| 3 | Run the two household rounds | Updated the moderator guide and opt-in metrics. Sessions are planned for Nov 28 and Dec 5. Record the actual outcomes and version used. |
| 4 | Shop one real week | Added a cart-to-received comparison to the guide. A shopper still needs to handle the signed-in retailer cart and report what came home. |
| 5 | Cook and photograph 12 recipes | Picked a provisional set spanning preparation styles, servings, and overlapping groceries. Use actual pilot choices, time the cooking and supply recipe-accurate photos. |
| 6 | Simplify the first minute | Put the next Plan action and grocery estimate above the optional dinner controls in the comparison build. Measure time to the first accepted list. |
| 7 | Put Browse all dinners in the open | Added a visible Browse all action, labeled food photos, and recipe previews with ingredients and steps. Added a way to inspect a recipe while the week is full. |
| 8 | Let households schedule dinners | Added optional dinner days, conflict handling, and requests such as “Change Tuesday’s dinner”. Dinner swaps retain the day and cooked days are protected. |
| 9 | Make pantry reuse quick | Added a Food at home shortcut, common staples, and visible confirmation for leftover quantities the shopper accepts. |
| 10 | Make the second week easier | Households can pick cooked dinners to repeat, start the next plan with them, and fill the rest. Leftovers are still offered for confirmation. |
| 11 | Use prices households actually paid | Plan shows a separate historical subtotal where the confirmed store and pack size match, with coverage and the oldest input date. Live prices and current cart totals remain separate. |
| 12 | Fix substitutions and missing items | Shoppers can record a different-size package of the same grocery. The replacement screen shows what is missing and uses confirmed stock while keeping the original shopping record. |
| 13 | Pilot live prices with one retailer | Prepared a one-store comparison and retained the local Kroger workflow. Requires a retailer the households use, authorized access and a shopper-controlled live run. |
| 14 | Add meals households actually ask for | Prepared recipe validation and photo intake for the next batch. Choose dishes from observed pilot requests so the additions fill a real gap. |
| 15 | Prove shared lists and data recovery | Kitchen backups now round-trip the current grocery checks. Schedule and checked grocery data are validated on import. Two physical iPhones and signed CloudKit access are needed to test shared lists. |
| 16 | Set up beta feedback and release checks | Added local, opt-in milestone counts and a user-controlled summary share under Help and more. Prepared the beta setup and support checklist. |
| 17 | Run a two-week TestFlight beta | Exported the signed pilot package locally and prepared tester instructions and group criteria. Xcode found no App Store Connect record for the app’s bundle ID. Registration, upload, beta review, recruitment, and the two-week trial are pending. |
| 18 | Test where AI adds value | Ran all 12 offline fixture cases with the automated checks passing. A live trial requires real requests with human recipe review, authorized access, and an agreed spending cap. |
| 19 | Test willingness to pay | The proposed $9 Starter Pack and sample storefront are ready for kitchen validation. Paid orders, refunds, and whether buyers use both weeks are future observations. |
| 20 | Prepare a small App Store launch | Updated listing copy, screenshot topics, privacy review and audience plan. Public release depends on repeat use, a support path, and the owner’s publication decision. |

Supporting material is in [the household guide](research/HOUSEHOLD-SPRINT-PILOT.md), [photo and kitchen checks](research/PHOTO-PLAN-2026-11-19.md), [store pilot](KROGER-PILOT.md), and [the launch kit](research/LAUNCH-KIT-2026-11-19.md). The private Devpost review cut already runs 2:11. It remains available alongside the local source candidate in `ios/build/24h-submission/rehearsal/` if the submission proceeds.
