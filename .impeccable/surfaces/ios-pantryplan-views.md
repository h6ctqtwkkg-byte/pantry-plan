---
version: 1
slug: "ios-pantryplan-views"
primary_target: "ios/PantryPlan/Views"
related_targets: []
---

# Pantry Plan native screens

Mode: Operate. Owner selected Summer Fruit Table on the decision page; answer key 258bab39 records summer, code-led, unchanged build path. Audience: families, couples and people cooking for themselves. Native iPhone. Preserve existing workflows and truthful demo/recorded/unknown/unconnected states. Chosen sketch: .impeccable/mocks/decision/identity003-summer.html; browser evidence: .impeccable/review/identity003-previews/identity003-summer.png. The sketch is composition authority, not native accessibility evidence.

## Direction contract

THESIS: A recognizable grocery planner whose dinner list, household and budget read together; replace the nested setup-card stack with clear continuous sections.

OWN-WORLD: White ground, strawberry action tint, peach section fields, deep green foreground accents; SF rounded headings and system body. Small consistent apple/citrus/berry/pear vectors, labeled native controls, flat rows and hairlines. No invented food photos or fruit-shaped navigation.

STORY: See budget and household, scan dinners, update pantry or request reviewed AI changes, then shop. Household editor supports one to eight people. Preserve every existing action and source/error state.

FIRST VIEWPORT: Native large Plan title with paired citrus/berry mark and Edit action; compact peach budget/household area, numbered continuous dinner rows, apple-marked pantry route and strawberry AI action. Native tabs below. Adapt row height and scroll at large text rather than shrinking or clipping; secondary save/new/basket actions remain reachable below. Signature: the paired fruit identity and stable section-specific fruit marks connect Plan, pantry and shopping; native push/sheet motion, gentle state updates with Reduce Motion respected.

FORM: Summer fruit table, grounded candidate 7, reroll 1; seed:ea50424c98d8a8ed. Existing layout may adapt to preserve real actions and accessibility, while retaining the chosen composition and grocery identity. Light use scene: home kitchen and bright grocery aisle; honor system dark appearance for evening use.

FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance

## November 4 extension: pantry-aware requests and actual store orders

Owner authorized Codex implementation directly. Preserve the Summer Fruit Table system and current tabs. Request clarified through structured input: history means **only actual store orders**, not saved shopping lists or checked-off trips. No shopping-trip archival feature ships.

Orders is a native push from Shop's history toolbar action and a labeled Store order history entry in Saved. Shipping state is unconnected, with an explicit reason and the verified external Walmart Purchase History link. A future approved provider can supply a latest-order peach region, previous-order rows and a read-only details push. Show store-reported totals only; unknown values stay unavailable. Fake provider data must visibly say Test order data. Empty, loading, failure, disconnected and expired-account responses remain distinct. Stored plans/checklists never create orders, and order data stays out of local plan backups and AI requests.

The AI request disclosure lists shared household/dinner/pantry inputs before sending, and a readable disclosure shows the exact positive pantry amounts. Existing price/source and request-review behavior stays intact. No new palette, typography, component style, raster asset or visual identity is introduced.

Verification constraint: owner explicitly prohibits running the simulator. Prior native screenshot fixtures establish the unchanged visual system only. This extension can receive host logic checks and a bounded build, but its rendered light/dark/Dynamic Type and interactive UI review remain unverified until a later authorized trial. Do not treat old screenshots as captures of Orders.

## November 5 extension: dinner plan to shopping list

The first Plan viewport has inline household size, dinner count and dinner budget in the existing peach region. Returning users see their current plan; each numbered dinner opens a read-only ingredient and serving detail with its unvalidated source stated. The apple pantry route opens a focused amount editor for ingredients used by the plan. Review shopping list continues to Shop.

Shop retains its citrus total, price-source labels and progress, then offers native copy/share and department headings above continuous checklist rows. A separate info action shows exact dinner quantities, pantry use, packages, leftovers and price source. Saved week details offer a modal reuse review with the current budget, household and pantry, explicit replacement pickers when needed, and a reviewed apply action. Actual store order access and the four tabs remain as before.

Inherit Summer Fruit Table palette, typography, vector marks and native motion. No new artwork or token change. The native build compiles, but new light/dark/large text views and interactions remain uncaptured while the simulator is off.

## November 9 revision: Navy and Oat palette and ease-of-use cut

The owner rejected the peach and strawberry colors, then rejected green outright ("no green"), and asked for the app to be super easy. This supersedes the OWN-WORLD colors above. The current palette is Navy and Oat, chosen after a review of color-emotion research for calm, clear everyday planning. It has warm oat neutrals (canvas `#FAF8F2` / `#141823`, surface `#EFEBE1` / `#252B39`), navy ink (`#1E2430` / `#F0EDF0`), and one navy action accent (`#283D63` light / `#ADC5FF` dark). Filled buttons use an adaptive fill under white text, `#283D63` light / `#5775A5` dark, so they keep a visible shape on the navy canvas. Red and amber are reserved for warnings. Fruit marks remain the only other color, as small grocery cues, with plum leaves and a golden pear. Exact tokens live in DESIGN.md and Views/Theme.swift.

Interaction cut, inside the existing Dinners / Shopping List / More tabs:
- First visit shows a one-line summary of the saved people, dinners and budget, one Plan dinners action, and a labeled Change setup that reveals the three fields. An invalid budget keeps them open beside its error.
- Returning Dinners shows the budget status in plain text, Change setup, one Shopping list action, then plain numbered meal names with a single gray chevron. Undo stays in the list header and Swap on the dinner screen.
- The Shopping List leads with large checkboxes and bold aisle names. The total, price source and warnings sit plain on the canvas. Add a grocery and List tools are quiet. Cook a dinner still appears once a current, valid, nonempty list is fully checked.

Rendering is unverified (simulator off).
