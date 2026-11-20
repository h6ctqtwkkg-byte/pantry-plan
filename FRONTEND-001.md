# FRONTEND-001: native redesign

**Date:** November 2, 2026 · **Implementation:** Claude Code · **Status:** implemented, built, and coordinator-reviewed on the default/light iPhone layout after fixes. See [QA-FRONTEND-001.md](QA-FRONTEND-001.md) for final evidence and remaining coverage; its newer observations supersede the implementation-time limits below.

UI only. `Core/`, `AppModel.swift`, storage formats, contracts and the gateway are unchanged.

## Problem and approach

The old Plan screen spent its first screenful on a serif header and a setup form. AI and meal actions sat below the fold, and everything else was a long stack of bordered cards. Now Plan opens as a compact overview. Setup, AI and basket detail each have their own screen, and the main next step is pinned on screen.

## Visual direction

A calm grocery utility, built around plain SF type and one strong green.

| Decision | Choice |
|---|---|
| Surfaces | Warm neutral canvas with borderless white surfaces (dark: near-black with lifted surfaces). Hierarchy comes from fill and spacing, not outlines |
| Accent | Green `#1A7346` (dark `#4FD08F`) for primary actions and progress. The app accent color matches |
| Type | System SF text styles only, so Dynamic Type applies. Tabular digits for money and counts. The serif headers are gone |
| Radii | Concentric: surface 24 = control 8 + the 16 pt surface inset. Badges are capsules |
| Inputs | Custom text fields have a 1 pt edge at 3:1 or better against both their fill and the surface, red when invalid. Surfaces stay borderless |
| Status color | Green, amber and red appear only with text, never as the only signal |
| Symbols | A small SF Symbols set, in the tab bar and on key actions |
| Motion | Pressed scale of 0.96 over 150 ms ease-out, only on enabled buttons with reduced motion off. Nothing else is animated |

## Screens

**Tabs: Plan, Shop, Pantry, Saved.** Prices moved out of the tab bar. It's a sheet from Plan and Shop, and a pushed screen from Edit week and Settings, so the old `.prices` route isn't stranded. Settings is the gear on every tab.

| Screen | What's on it |
|---|---|
| **Plan** ("This week") | People, dinners and budget summary with Edit. Tappable price source badge. Plan button (primary until a current plan exists, then a quieter "Plan again"). AI entry card. Budget status, dinners with Swap and Undo, basket summary, Save week and New week. **Go shopping** bar pinned at the bottom with item count and total |
| **Edit week** (sheet) | People and dinners steppers, budget, price source, allowed recipes |
| **Ask AI** (sheet) | Request field, send and cancel, then review: how the request was read, provider, what was left out with the not-an-allergy-check warning, keep toggles, **See what AI changed** |
| **Basket** (pushed) | Items, pantry use, leftovers, "How the numbers add up", store status |
| **Shop** | Total (or "Total incomplete" with the known amount and how many items have no price), checklist progress and source badge, then one readable list: item, packages, where the price came from, price or "No price". Budget warning only when not within budget. Store status with disabled **Send to store** |
| **Pantry** | Grouped by real unit (weight, volume, count) with search, stocked count, "This plan needs…" hints, and a keyboard **Next** button that moves through the fields |
| **Saved** | Browsable week list with date, dinner count, total and source badge. Detail has its own checklist, basket and Delete. Weeks still read their own snapshot |
| **Prices** / **Price editor** | Demo or My recorded, per-item status, editor with keyboard Done |
| **Settings** | Prices link, store label, AI gateway, backup and restore, About, erase |

**AI entry states:** "AI not connected" opens Settings. Otherwise it shows ready, running with Cancel, suggestions to review, or the failure message. Closing the sheet doesn't lose a running request or a review.

## Honesty and copy

- **Price source** shows as a badge on Plan, Shop, saved weeks and Prices, and each Shop line names its source. Nothing reads as live store data.
- **The demo notice** stays on the Plan overview. Longer reference text moved into disclosures.
- **Settings About** is rewritten. The stale "no server" line now says planning stays on the device, and that optional AI requests go through a gateway to its hosted provider.
- **Backup note** now says a plan using AI-adapted recipes can only be restored in this app.
- **Nothing invented:** no photos, cooking times, ratings, nutrition, savings or store claims. Pantry groups use the existing units, not made-up grocery categories.

## Actions preserved

Everything from the old UI is still reachable:
- **Plan:** people, dinners, budget, recipe toggles, price mode, plan, invalid pantry link to Pantry, stale plan warning, swap, undo, save week, start new week
- **AI:** request, cancel, keep or drop, adaptation details, apply, dismiss
- **Shop:** checklist, clear checks, record prices
- **Pantry:** quantity entry with inline errors
- **Prices:** record, edit, clear
- **Saved:** save, open, check off, delete
- **Settings:** store label, gateway, export, restore, erase

## Accessibility, as implemented

Text styles throughout, with side-by-side layouts stacking at accessibility sizes. Light and dark colors. Controls have a 44 pt minimum height. VoiceOver labels on steppers, fields, swap, checklist state and comparisons. Keyboard Done on every number pad, plus interactive keyboard dismissal. Reduced motion is respected, and disabled buttons change color. **None of this has been tested with VoiceOver or at large text sizes yet.**

## Verification

| Check | Result |
|---|---|
| `xcodebuild`, generic iOS Simulator destination, 2 jobs, no simulator booted | **BUILD SUCCEEDED** |
| Host logic tests (`ios/scripts/run-logic-tests.sh`) | 75 executed, 1 skipped, 0 failed. These don't cover views; they confirm the unchanged logic still works |
| Simulators booted afterward | 0 |

No tests were added for visual styling, as agreed. Node tests weren't rerun because no JavaScript changed.

## Review fixes

- **Incomplete totals:** the short "$20.00+" form is gone. The Go shopping bar, Plan basket summary and Saved list now say "$20.00 known, total incomplete", and Shop's headline says "Total incomplete". So "$0.00" can't read as a full or free basket.
- **Go shopping bar:** it stays on one line when that fits and stacks when it doesn't, including at accessibility sizes. Text is not shrunk.
- **Input edges:** the AI request and Pantry fields now have a visible edge, using `#82867C` in light mode and `#737A71` in dark. Calculated contrast is 3.72:1 against the surface and 3.38:1 against the field fill in light mode, and 3.78:1 and 4.20:1 in dark mode. System fields in Forms are unchanged.
- **Radii:** changed from 20 and 12 to 24 and 8, so the corners are concentric at the 16 pt inset. This also makes buttons slightly crisper.

## Visual QA fixes

- **Metric row:** in the coordinator's first render, People and Dinners collapsed to blank slivers while Budget took the row. My `layoutPriority` on Budget caused it. All three now share equal columns, and they stack into full-width rows when the widest value or text size won't fit one column. Labels and values aren't shrunk or hidden. **Awaiting a re-render.**

## Limits

- **Partly rendered.** The coordinator has seen the first build at default text size on iPhone 17 Pro. The rest of the layout, dark mode, large text and sheet behavior are still unverified.
- **Check these first in QA:**
  - the pinned shopping bar over the tab bar
  - budget metric width at large budgets and text sizes
  - the keyboard toolbar across sheets
  - the search field in Pantry
- **Native AI round trip** is still unverified. Only the standalone live check passed, by the user's report.
- **`http://localhost:8787`** still hasn't been tried in the simulator.
- **No store is connected.** Walmart is unconnected and its application is unsent. **Send to store** stays disabled.
- **The web app** is unchanged and now looks different from the native app.

## Files

**Rewritten:** `ios/PantryPlan/Views/Theme.swift`, `PlanView.swift`, `AIDraftViews.swift`, `BasketViews.swift`, `ShopPantryViews.swift`, `PricesView.swift`, `WeeksSettingsViews.swift`, and `ios/PantryPlan/App/PantryPlanApp.swift`

**Changed:** `ios/PantryPlan/Assets.xcassets/AccentColor.colorset/Contents.json`, `ios/IOS-BUILD.md` (screen list)

**New:** `FRONTEND-001.md`
