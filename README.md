> Quick start: see [START-HERE.md](START-HERE.md). Local bundle: `Pantry Plan.zip`; static hosting assets: `dist/`. Independent review: [QA-002.md](QA-002.md).

# Easy Dinners

**Pantry Plan** (renamed Easy Dinners in the latest code) plans a household's dinners for the week and turns them into one grocery list counted in whole packages. The main app is the native iPhone app in `ios/`. The web app described after this section is the older version.

## Run the iPhone app

You need a Mac with Xcode. The app was built and tested with Xcode 27 (beta) and targets iOS 17 or later. No account, store login or AI key is needed.

1. Open `ios/PantryPlan.xcodeproj` in Xcode.
2. Choose the **PantryPlan** scheme and an iPhone simulator, then press Run (⌘R).
3. The app opens with a suggested week of sample dinners. Prices are fictional examples.

If Xcode reports a signing error, choose your own team under **Signing & Capabilities**, or build from Terminal without signing:

```bash
xcodebuild -project ios/PantryPlan.xcodeproj -scheme PantryPlan -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

**Built during the Global AI Builder's Challenge (November 21–28, 2026): the post-pickup swap.** In **Cook**, open a dinner you haven't cooked and tap **Make another dinner**. Confirm what came home, then tap **Confirm and find dinners**. The app offers replacements that leave enough groceries for your other planned dinners, or says what you'd need to buy. The swap uses no AI. Its tests are in `ios/PantryPlanTests/AfterShoppingTests.swift`.

**Logic tests on the Mac:** `bash ios/scripts/run-logic-tests.sh` runs the native test suite through Swift Package Manager in a few minutes. It uses `/Applications/Xcode-beta.app` unless you set `DEVELOPER_DIR` to another Xcode.

**AI (optional):** dinner ideas come from Claude Haiku through a small gateway on your Mac, using your own Anthropic API key. See [HAIKU-IPHONE.md](HAIKU-IPHONE.md). Without it the app says "AI not connected" and everything else works.

## The older web app

A local-first, installable mobile web app (PWA) that plans a household's **dinners** for the week within a
grocery budget, uses what's already in the pantry, and prices the basket by **whole packages**.

> **Sample content.** The 7 recipes are unvalidated samples (no cooking instructions, no nutrition or allergy
> information). **Demo prices are fictional.** "My recorded prices" are only prices you typed in, each tied to
> the date you saw it; they are not live prices. No store is connected.

## Run it

Node.js 20+ only. No `npm install`, no dependencies, no network calls.

```bash
cd "Grocery Budget App"
npm test                       # all unit tests (node --test)
node scripts/qa-generated.js   # lead's independent generated check of the engine
npm start                      # http://127.0.0.1:5173/
```

Open the URL in Chrome, Edge or Safari **on this computer**. For the phone layout use the browser's
responsive/device mode (375 px works). The server binds to 127.0.0.1 only, so a real phone cannot reach it;
phone installation needs hosting, a later step. Service workers are allowed on `127.0.0.1`, so install and
offline work locally.

## What it does

**Plan** (primary)
- Choose 1–8 people, 1–7 dinners and a budget, then tap **Plan my dinners**. It plans dinners only, not breakfasts, lunches or snacks.
- The planner checks **every** combination of the allowed recipes, with repeats allowed (1,716 combinations for 7 dinners × 7 recipes). It prices each one as a real basket: needs combined across all dinners, pantry subtracted once, rounded up to whole packages.
- Choosing a plan:
  1. Among fully priced plans within budget, the most different recipes wins, then the lowest cost.
  2. If none fits, it picks the cheapest fully priced plan and shows the exact amount over budget.
  3. Dinners are never dropped to hit the budget.
  4. An unknown price is never treated as $0. If no plan can be fully priced, the result says so and names the unpriced items.
- Recipe quantities scale to the household as `ceil(qty × people ÷ servings)`. Grams, millilitres and counts all round up, so counts are never fractional.
- **Swap** any single dinner, repeats included, and **Undo** step by step. If you change people or dinners after planning, the app flags that the plan is out of date.
- The basket shows, for each item: what you're buying in whole packages, what the recipes need, what comes from the pantry, purchased leftovers, and purchased-cost-used + purchased-value-left = subtotal.

**Shop**: a checklist of the basket that stays saved on this device. Checking items off never changes the pantry.

**Pantry**: whole-number quantities in g, ml or ct, saved as you type. It's never reduced automatically.

**Prices**
- **Demo prices**: fictional, read-only.
- **My recorded prices**: everything starts unknown, and demo values are never used as a fallback. For each item you can enter package size, price, the date you saw it, and a store label (defaults to "Walmart" as a label only; no connection or affiliation).
- A price only counts once it has a package size and a date, and the date can't be in the future.

**Weeks**
- **Save this week** stores a named snapshot: dinners, the exact prices and package data used, the pantry at that moment, the basket and the checks.
- Snapshots reopen on their own with their own checklist. Later price, pantry or check changes don't alter them.
- **Start a new week** clears the plan and checks but keeps pantry, prices and saved weeks.

**Settings**
- Default store label.
- **Export backup** downloads a JSON file. **Restore from file** validates the whole file first and leaves current data unchanged if anything is invalid.
- Install instructions and erase-all-data, which needs a second tap to confirm.

**PWA**
- Manifest with standalone display and locally generated icons (`node scripts/make-icons.js`).
- The service worker caches only the 17 listed app files; your data lives in localStorage, never in Cache Storage.
- Works offline after the first visit and shows an offline banner. When a new version is installed, an "Update ready, reload" banner appears and you choose when to reload.

## Files

| Path | Role |
| --- | --- |
| `src/engine.js` | Original basket engine (unchanged from BUILD-001) |
| `src/meals.js` | Dinner-slot adapter: scaling, repeats → unique slot records, swap, ordering |
| `src/planner.js` | Exhaustive multiset planner and ranking rules |
| `src/prices.js` | Demo vs recorded price catalogs, price-entry validation |
| `src/store.js` | Data schema, validation, corrupt-data recovery, weeks, backup import/export |
| `src/plan.js` | Undo history helpers (from BUILD-001) |
| `src/app.js` | UI only (rendering, events, routing, service worker registration) |
| `index.html`, `styles.css`, `manifest.webmanifest`, `sw.js`, `icons/` | App shell and PWA |
| `data/sample-catalog.js` | 18 ingredients with fictional demo prices, 7 unvalidated recipes |
| `test/*.test.js` | Unit tests incl. an independent brute-force planner oracle |
| `scripts/serve.js`, `scripts/make-icons.js` | Local server, icon generator (Node built-ins only) |

## Limitations

- 7 sample recipes only; no recipe editing, no cooking steps, no nutrition, no allergy screening (recipes can only be included or excluded).
- One product per ingredient; no brands, substitutions or stock status. Tax, fees and deposits aren't included.
- No automatic store prices. Walmart access is gated and unresolved; see `WALMART-FEASIBILITY.md`.
- Data is per browser. Clearing site data erases it unless you exported a backup.
- If no plan can be fully priced, the fallback picks the plan with the fewest unpriced items, which can mean the same recipe every night.
- The Undo history clears when you re-plan.

## Native iPhone app

The SwiftUI app under `ios/` opens with a suggested week and runs dinner discovery, basket estimates and cooking guidance on device. Plan includes **Find dinners for me**, **Browse all**, **Swap**, and **Add your own**. Use **Days and pantry** to schedule a dinner or confirm food already at home. Custom dinners can attach a recipe-card photo for Cook. Shop and Cook use the packages received to suggest swaps while preserving the original shopping list.

Use [the iOS build guide](ios/IOS-BUILD.md) for setup, [the roadmap checklist](SPRINT-BACKLOG.md#november-26-roadmap-execution) for implementation and open checks, and [the household pilot guide](research/HOUSEHOLD-SPRINT-PILOT.md) for the fixed pilot build and sessions on November 28 and December 5.
