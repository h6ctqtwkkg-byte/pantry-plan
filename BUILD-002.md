# BUILD-002: Pantry Plan installable local-first PWA

**Date:** November 1, 2026 · **Built by:** Claude · **Status:** delivered for Codex QA. Not yet accepted.

## Scope delivered

1. **Automatic dinner planning.** 1–7 dinners for 1–8 people, with budget, pantry, repeats and recipe include/exclude.
   - The search is deterministic and exhaustive: every multiset of the allowed recipes, at most C(13,7) = 1,716 for 7×7.
   - Each candidate is priced as a true aggregate whole-package basket after pantry.
2. **Polished mobile-first and desktop UI.**
   - Plan / Shop / Pantry / Prices / Weeks tabs plus Settings: a bottom tab bar on phones, top tabs from 820 px.
   - Cream and forest-green palette with serif headings.
   - "Plan my dinners" is the main action, with per-dinner Swap, multi-step Undo, the package basket and a saved checklist.
3. **Demo prices vs My recorded prices.**
   - Recorded mode starts fully unknown and never falls back to demo values.
   - Each entry has package size, price, the observation date (required for a price to count, no future dates) and a store label (default "Walmart", label only).
4. **Saved weeks.**
   - A named, self-contained snapshot that reopens on its own with its own checks.
   - "Start a new week" clears the plan and checks but keeps pantry, prices and weeks. The pantry is never consumed silently.
   - JSON backup export, and restore that is validated and atomic.
5. **PWA.**
   - Manifest (standalone) and locally generated icons.
   - App-shell service worker caching only the 17 app files.
   - Offline banner, an "update ready" prompt, and honest install guidance.

Not done, as instructed: no store connection, scraping, accounts, terms, credentials, paid APIs, hosting or financial actions.

## Architecture

```
data/sample-catalog.js  (7 sample recipes, 18 ingredients, fictional demo prices)  [unchanged]
        │
src/prices.js   buildCatalog(sample, 'demo'|'recorded', priceBook) → engine-ready catalog
        │       recorded: unpriced → priceCents null; unknown package → packageKnown:false
src/meals.js    dinner slots [recipeId…] + people → unique slot recipes ("dinner-2:lentil-soup"),
        │       quantities ceil(qty×people/servings); basketForSlots() → engine
src/engine.js   computeBasket()  [unchanged since BUILD-001; same SHA-256]
        │
src/planner.js  enumerate multisets → rank → orderSlots (spread repeats) → final basket
src/store.js    schema v1, validateData/validateWeek (weeks must recompute through the engine),
                loadData (corrupt → defaults + ".corrupt" copy), import/export, makeWeek, startNewWeek
src/app.js      UI only: renders with escaped strings, hash routing, events, SW registration
sw.js           cache-first for the listed shell files only; navigation → cached index.html
```

**Planner ranking** (deterministic; ties broken by the lexicographically smallest recipe-index multiset):
1. Fully priced plans within budget: highest variety (distinct recipes), then lowest cost.
2. If none is within budget, fully priced plans: lowest cost, so the smallest overrun, then variety. The overrun is reported exactly.
3. If no plan is fully priced: fewest unpriced items, then variety, then known cost. Status "unknown" with the missing items named.

Never: dropping dinners, treating unknown prices as $0, or letting an unpriced plan beat a priced one.

**Engine compatibility:** `src/engine.js`, `src/plan.js`, `data/sample-catalog.js`, `test/engine.test.js` and `test/sample-catalog.test.js` are byte-identical to the accepted BUILD-001 files. Your `scripts/qa-generated.js` was not touched.

## Files changed or added

- **Added:**
  - `src/meals.js`, `src/planner.js`, `src/prices.js`, `src/store.js`
  - `sw.js`, `manifest.webmanifest`, `icons/` (5 files), `scripts/make-icons.js`
  - `test/planner.test.js`, `test/store.test.js`
  - `BUILD-002.md`
- **Rewritten:** `src/app.js`, `index.html`, `styles.css`, `README.md`, `package.json` (renamed, `icons` script added)
- **Edited:** `scripts/serve.js` (content types for `.webmanifest` and `.png`, startup text; still 127.0.0.1 only)
- **Untouched:** `PROJECT.md`, `QA.md`, `WALMART-FEASIBILITY.md`, `scripts/qa-generated.js`

## Test results

`npm test` (Node 22.23.4): **59 tests, 11 suites, 59 pass, 0 fail.** That's 28 original + 31 new.

New coverage:
- **Planner vs independent oracle:** 300 seeded random catalogs, pantries, budgets and exclusions. The oracle enumerates every ordered sequence (R^D), uses floating-point scaling and iterative package counting, and never touches the engine, adapter or planner. Status, chosen multiset, known subtotal, missing count, dinner count and exact overrun must all match.
- **1,716 combinations** evaluated for 7×7.
- **Planner rules:**
  - variety beats a cheaper repeat
  - repeats are used when they're the only way to fit
  - shared packages are aggregated across repeats
  - no-fit falls back to the cheapest plan with the exact overrun
  - a priced plan beats an unpriced one
  - an all-unpriced plan reports unknown with the items named
  - pantry can neutralise an unpriced item
  - exclusions are respected, including an empty allowed set
  - out-of-range inputs are rejected
  - results are deterministic
- **Scaling and adapter:** exact `ceil` for grams, ml and counts; repeats become unique slot records; spreading repeats; swap rules.
- **Price modes:** recorded starts unknown with no demo fallback; a price needs a package size and a date; demo ignores the price book.
- **Persistence:**
  - default load and round-trip
  - corrupt JSON and structurally invalid data recover, keeping the corrupt copy
  - throwing storage (private mode) still works
- **Backup:** export → import round-trip; 11 invalid backups are each rejected with a validation error; a script-like name is kept as plain text.
- **Weeks:** a snapshot reproduces its basket; snapshots are isolated from later pantry, price and check changes; a new week keeps pantry and prices; the 100-week cap.
- **Price entries:** missing date, future date, impossible date, zero package and over-long store label are all rejected.

Mutation checks: I broke the code on purpose five ways, and each made the suite fail.

| Deliberate bug | Tests failed |
| --- | --- |
| Prefer cost over variety | 2 |
| Treat unknown-priced plans as priced | 4 |
| Floor instead of round-up scaling | 2 |
| Recorded mode falling back to demo prices | 2 |
| New week wiping the pantry | 1 |

**Browser walkthrough** (Playwright Chromium, 375×812 phone and 1280×860 desktop):
- no horizontal overflow on any view
- no page or console errors
- every button, input, select and tab bar link is at least 44 px tall (the banner button was fixed to pass this)

Behaviour checked in the walkthrough:
- **Demo plan:** 2 people, 5 dinners, $60 gives "$39.11 under budget, basket $20.89", 5 different recipes. The chili isn't chosen because its demo seasoning price is intentionally missing.
- **Swap and undo:** swapping dinner 1 and undoing restores the plan exactly. Changing people shows the "plan is for…" banner.
- **Input validation:** a budget of `12.345` and a pantry entry of `2.5` are rejected inline.
- **Checklist:** checks survive a reload. Week checklists are independent of the current one.
- **Week names:** a week named `<img src=x onerror=…>` renders as text and the handler never fires.
- **Recorded mode:**
  - all lines show "price not recorded"
  - status "Can't confirm the total", with the missing items named
  - a price saved without a date or with a future date is rejected
  - a dated price saves and shows "seen Oct 30, 2026 at Walmart"
- **New week:** plan null, checks empty, pantry identical, saved weeks kept.
- **Export and restore:** export downloads `pantry-plan-backup-YYYY-MM-DD.json`. Restoring an invalid file leaves stored data byte-identical; restoring a valid file succeeds.
- **Service worker:** active, a single cache `pantry-plan-v1.0.0` holding exactly the 17 shell files.
- **Offline:** an offline reload loads the app with the offline banner, and planning still works.
- **Corrupt storage:** shows the recovery banner and keeps the `.corrupt` copy.

## Honest gaps

- **Content:** 7 sample recipes, unvalidated. One of them, "Egg & salsa breakfast wraps", is treated as a dinner option. No cooking steps, nutrition or allergy screening. Only recipe-level include/exclude.
- **Fallback with no priced plan:** "fewest unpriced items" can choose the same recipe every night. In recorded mode with only rice priced, it picked egg fried rice ×5. This follows the agreed rule, but users must record prices before plans look good.
- **Prices:** one product per ingredient. Tax, fees, deposits, sales and stock aren't modelled. Recorded prices are observations, not current prices. No Walmart access; see `WALMART-FEASIBILITY.md`.
- **Undo:** history covers swaps since the last automatic plan. Re-planning clears it.
- **Storage:** data is per browser with no sync. Clearing site data erases it unless a backup was exported. Other tabs reload on the `storage` event, which would also discard a half-typed invalid field in another tab.
- **Service worker updates:** shipped file changes need a `VERSION` bump in `sw.js`, otherwise installed copies keep serving cached files. Not yet tested: the update flow in a real installed app, iOS Safari install, Android install.
- **Accessibility:** checked by automated walkthrough only (labels, live regions, focus moves on navigation, 44 px targets). No screen-reader or full WCAG audit.
- **Hosting:** none. The server is local-only, so phone install isn't possible until hosting is decided.

## QA-002 targeted fixes (Nov 1, 2026)

Narrow fixes for Codex's QA-002 findings. No new features. No style changes (`styles.css` untouched).
The engine, sample catalog and BUILD-001 tests are unchanged, and lead-owned files and scripts were not touched.

| # | Finding | Fix |
| --- | --- | --- |
| 1 | The "cheapest full plan" and "no plan can be fully priced" claims stayed visible after swaps or input changes. | `app.js` stores a signature of the planner's inputs: slots, people, budget, pantry, allowed recipes, price mode, and recorded prices. Those claims only show while the current state still matches it. Any swap, pantry, budget, recipe or price edit removes them, and undoing back to the planned state brings them back correctly. |
| 2 | Check identity was `ingredientId:packages`, so a ticked item stayed ticked after its package size changed, and demo ticks carried over to recorded items. | New pure `checkKey(line, product)` in `store.js`: `source\|ingredient\|packageQty×packages`, or `source\|ingredient\|unknown-need<qty>` when the package size is unknown. Saved-week checklists use their own snapshot products, so they stay independent. |
| 3 | Planning ignored invalid pantry fields and used the last saved pantry. | `runPlanner` refuses while any typed pantry value is invalid. It names the items and links to Pantry, and the existing plan is left unchanged. |
| 4 | Restoring a backup accepted saved weeks that were inconsistent, and future-dated current prices. | `validateWeek` now enforces each of the rules listed below this table. `validateData`/`importJSON` reject future-dated current prices using the local date by default (an explicit `today` can be passed). |
| 5 | A fresh start or reset pre-filled the sample pantry. | `defaultData`/`loadData` default to an empty pantry and the app passes none. The optional "load sample pantry" was not added. |

Rules `validateWeek` now enforces for each saved week:
- every product's source matches the week's price mode
- demo products have a known package size and no date
- recorded priced products have a known package size and a date that isn't in the future
- recorded unpriced products have no date
- an unknown package size is stored as 1 unit
- exactly one expanded recipe per dinner: `dinner` is 1..n in order, `servings === people`, and `id === "dinner-<n>:<baseRecipeId>"`
- `recipeIds` match those recipes one-to-one, in order

`sw.js` cache version is bumped to `pantry-plan-v1.0.1`.

**Files changed:** `src/store.js`, `src/app.js`, `sw.js`, `BUILD-002.md`. **Added:** `test/qa002.test.js`.

**Tests:** `npm test` gives **78 tests, 15 suites, 78 pass, 0 fail** (59 before plus 19 QA-002 regressions).

Reverting each fix makes tests fail:

| Fix reverted | Tests failed |
| --- | --- |
| Source/mode check | 2 |
| Servings check | 2 |
| Restore date check | 2 |
| Old check key | 3 |
| Prefilled pantry | 1 |

**Browser regression** (Playwright, 375 px):

| Fix | What I checked | Result |
| --- | --- | --- |
| 5 | Fresh start | Pantry is empty |
| 1 | $5 budget, plan, then swap dinner 1 | "cheapest full plan" shows before the swap and is gone after it |
| 1 | Undo the swap | The claim correctly returns |
| 1 | Edit the pantry | The claim is gone |
| 3 | Eggs typed as `1.5`, then plan | Blocked with "Fix the pantry amount for Eggs before planning" and a Pantry link; saved plan unchanged |
| 3 | Fix eggs, plan again | Plans normally |
| 2 | Tick rice on the demo list, switch to recorded mode | Rice is not ticked |
| 2 | Tick rice, change its package from 907 g to 2,000 g (still 1 package) | Rice is no longer ticked |

No page errors. The active cache is `pantry-plan-v1.0.1`.
