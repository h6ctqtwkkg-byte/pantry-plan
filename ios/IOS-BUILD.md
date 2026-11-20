# Pantry Plan: native iOS (SwiftUI) build

**Date:** November 2, 2026 · **Implementation:** Claude · **Status:** BUILD SUCCEEDED on the Mac (Xcode 27.0, 27A5209h) before BUILD-003. **Native logic tests now run on the Mac host: 75 executed, 0 failed** (see ../BUILD-003.md). **Simulator XCTest is still unresolved** and stalls before any test runs. Views are type-checked only under BUILD-003, and the project has not been rebuilt in Xcode since.

## Build status (verified)

**Build:** verified by the coordinator on November 2, 2026.
- Command: `xcodebuild … -scheme PantryPlan -destination "platform=iOS Simulator,id=…" CODE_SIGNING_ALLOWED=NO build`
- Toolchain: `DEVELOPER_DIR=/Applications/Xcode-beta.app/Contents/Developer`
- Result: **BUILD SUCCEEDED**
- The first build had one error: `AppModel.swift:40:31: main actor-isolated static property 'defaultURL' can not be referenced from a nonisolated context`. Fix: `defaultURL` and `centsText` are now `nonisolated static`. No other diagnostics followed.

**Simulator tests:** **NOT RUN. 0 executed, 0 passed, 0 failed.** Host-only logic tests are separate: run `ios/scripts/run-logic-tests.sh`.
- `xcodebuild test` was tried on iOS 26.4.1 (iPhone 17 Pro, 23E254a) and iOS 27.0 (iPhone 17 Pro, 24A5370g). Both stalled before any test ran, and the coordinator stopped them. This was a test-infrastructure stall, not an assertion failure.
- Evidence (`build/logs/test.log` and the `.xcresult` diagnostics):
  - Repeated: `unable to connect to "com.apple.instruments.deviceservice.lockdown" … DTServiceHubClient failed to bless service hub for simulator iPhone 17 Pro … 'localDeviceConnectionWithError:' failed but didn't provide an error.`
  - The session log shows that testmanagerd connected and the host app **launched (`Launched app with identifier: local.pantryplan.PantryPlan`) with `"wait_for_debugger" = 1`**. After that, the test bundle never connected ("Listening for proxy connection request from the test bundle"), and the run was cancelled (`Testing was canceled`).
- Working diagnosis: the scheme's test action launches the host app suspended so the LLDB debugger can attach. Attaching appears to depend on the Instruments/DTServiceHub service that fails to start ("bless"). The app then stays suspended, so XCTest never starts. This is an inference from the logs, not yet confirmed.
- Next diagnostic: see "Test diagnostic" below.

The **app code is not implicated**. The build succeeded, and no test code ran.

## Test diagnostic (narrow, non-destructive)

`ios/scripts/diagnose-tests.sh` and an extra shared scheme, `PantryPlan-TestNoDebugger`. This scheme is identical to `PantryPlan` except that its Test action uses no debugger (POSIX-spawn launcher). The main `PantryPlan` scheme and all app code are unchanged.

```bash
cd ".../Grocery Budget App/ios"
DEVELOPER_DIR=/Applications/Xcode-beta.app/Contents/Developer SIM_ID=<udid> ./scripts/diagnose-tests.sh
```

The script runs these steps and writes `build/logs/diagnose.log` and `build/logs/test-nodebugger.log`:
1. **Read-only checks:**
   - `xcodebuild -checkFirstLaunchStatus`: non-zero means Xcode-beta's first-launch components are missing. The script does not install them.
   - `DevToolsSecurity -status`: whether debugger attach is authorised. Read only; the script changes nothing.
   - `simctl list runtimes`
2. **Boots the chosen simulator** and waits with `simctl bootstatus -b`.
3. **Installs and launches the app without a debugger** and takes a screenshot (`build/diagnose-launch.png`). This proves the app itself starts.
4. **Runs the tests with the no-debugger scheme** and stops after 240 s (`LIMIT=` overrides).

It doesn't erase or reset simulators, accept licenses, install components, or touch `xcode-select` or security settings.

How to read the results:

| Step 4 result | Meaning | Next step |
| --- | --- | --- |
| Tests execute | The debugger-attach path was the blocker | Report pass/fail counts. Either keep the no-debugger test action or fix the debugger path; the coordinator decides |
| Same stall, `checkFirstLaunchStatus` non-zero | Xcode-beta components are incomplete | Coordinator or user decides whether to run Xcode-beta's first-launch install. That is an install, so the script doesn't do it |
| Same stall, everything else OK | Simulator/CoreSimulator service issue in this beta | Try one run from the Xcode GUI (⌘U) with the simulator already booted. Otherwise record it as an Xcode-beta limitation |

## Open and run

Requires Xcode 16 or later (verified installed: `/Applications/Xcode-beta.app`, Xcode 27.0 build 27A5209h). The project uses file-system-synchronized groups (project format 77), which Xcode 15 and earlier can't open.

### Xcode (GUI)
1. Open `ios/PantryPlan.xcodeproj` in Xcode-beta.
2. Pick the **PantryPlan** scheme and any iPhone simulator.
3. ⌘R runs the app. ⌘U runs the tests.

No team or signing setup is needed for the simulator.

### Command line (no global setting changes)

```bash
cd "/Users/nbrew/Documents/Codex/2026-11-01/i-want-to-make-money-with/Grocery Budget App/ios"
DEVELOPER_DIR=/Applications/Xcode-beta.app/Contents/Developer ./scripts/build-and-test.sh          # build + test + run
DEVELOPER_DIR=/Applications/Xcode-beta.app/Contents/Developer ./scripts/build-and-test.sh build    # build only
DEVELOPER_DIR=/Applications/Xcode-beta.app/Contents/Developer ./scripts/build-and-test.sh test     # tests only
```

The script:
- picks the first available iPhone simulator (override with `SIM_ID=<udid>`)
- writes `ios/build/logs/build.log` and `test.log` and an `.xcresult` bundle
- for `run`: boots the simulator, installs and launches the app, and saves `ios/build/launch-screenshot.png`

Everything it produces is under `ios/build/`, which is git-ignored.

Equivalent raw commands:
```bash
export DEVELOPER_DIR=/Applications/Xcode-beta.app/Contents/Developer
xcrun simctl list devices available | grep iPhone          # pick a UDID
xcodebuild -project PantryPlan.xcodeproj -scheme PantryPlan -destination "platform=iOS Simulator,id=<UDID>" \
  -derivedDataPath build/DerivedData CODE_SIGNING_ALLOWED=NO build
xcodebuild -project PantryPlan.xcodeproj -scheme PantryPlan -destination "platform=iOS Simulator,id=<UDID>" \
  -derivedDataPath build/DerivedData CODE_SIGNING_ALLOWED=NO test
```

**Minimum iOS:** 17.0. It uses the Observation framework (`@Observable`), `onChange(of:){old,new}`, `DatePicker` ranges and the `fileImporter`/`fileExporter` APIs. iPhone only, portrait.

## Project layout

```
ios/
  PantryPlan.xcodeproj/                 project (format 77) + shared schemes "PantryPlan" and "PantryPlan-TestNoDebugger" (diagnostic)
  PantryPlan/
    App/PantryPlanApp.swift             @main, TabView (Plan · Shop · Pantry · Saved) + Settings and Prices sheets (see ../FRONTEND-001.md)
    App/AppModel.swift                  @Observable state, every user action, JSON-file persistence
    Core/Engine.swift                   port of src/engine.js (integer cents/units, whole-package basket)
    Core/Meals.swift                    port of src/meals.js (scaling ceil(qty×people/servings), repeats, swap)
    Core/Planner.swift                  port of src/planner.js (exhaustive multiset search + ranking)
    Core/Prices.swift                   port of src/prices.js (demo vs recorded, dated prices, no fallback)
    Core/Store.swift                    port of src/store.js incl. QA-002 rules; web-compatible JSON
    Core/SampleData.swift               same 7 unvalidated recipes / 18 fictional products as the web app
    Views/                              Plan, Shop, Pantry, Prices (+ editor), Weeks (+ detail), Settings, shared views
    Assets.xcassets                     AppIcon (1024 px, generated from the web icon artwork), AccentColor
  PantryPlanTests/                      XCTest: Engine, Planner, Store, AppModel, web backup fixture
  scripts/build-and-test.sh
  scripts/diagnose-tests.sh             diagnostic only (test-session stall)
```

The Core files are a direct port of the accepted JS modules: same function names, same rules and the same error messages. The web app is untouched.

## Feature coverage vs the accepted web app

| Behaviour | Native implementation |
| --- | --- |
| Automatic planning, 1–7 dinners, 1–8 people, budget, pantry | `planDinners` evaluates every multiset (1,716 for 7×7). Plan tab steppers, budget field, "Plan my dinners" |
| Integer cents/quantities, whole packages after aggregate pantry subtraction | `computeBasket`: needs are aggregated first, pantry is subtracted once, then rounded up. 128-bit exact round-half-up for purchased cost used, so used + left = subtotal |
| Scaled and repeated meals, exclusions | `expandSlots` gives unique `dinner-N:recipe` records. Recipe toggles sit in a "Recipes the planner may use" disclosure |
| Variety first within budget; cheapest full plan when over; honest missing prices | `Rank.within/over/unknown`, the same as the web. A plan is never dropped and an unknown price is never $0 |
| Swaps and undo | A Swap menu per dinner (repeats allowed) and a multi-step Undo |
| Shopping checklist | Shop tab. Saved per item. Identity is `source\|ingredient\|packageQty×packages` (QA-002 #2) |
| Dated recorded prices, no fictional fallback | Prices tab: Demo/My recorded segmented control. The editor has package size, price, a date picker that can't go past today, and a store label (default "Walmart", label only) |
| Fresh pantry empty | `defaultData()` has an empty pantry |
| Saved isolated weeks | Snapshot with its own catalog, pantry and checks. Detail view with its own checklist and delete. "Start a new week" keeps pantry and prices |
| Local persistence | `Application Support/PantryPlan/data.json`, atomic writes, file protection. A corrupt file falls back to defaults and is kept as `data.json.corrupt`, with an alert |
| Backup export / validated import | Settings → Export (Files) / Restore. Validated as a whole and atomic. **The same JSON format as the web app**: a web export imports natively (tested) and native exports write explicit `null`s like the web |
| QA-002 #1: claims only for matching inputs | `planSignature()` covers slots, people, budget, pantry, allowed recipes, mode and recorded prices. `currentRun` is nil unless it matches |
| QA-002 #3: invalid pantry blocks planning | Invalid typed values are never saved. Plan shows "Fix the pantry amount for … before planning" with a "Go to Pantry" button |
| QA-002 #4: backup validation | Price source must match the week mode. Recorded prices need a date and size and can't be future-dated. One recipe per dinner, servings = people, sequential dinners, matching ids. Future current prices are rejected using the local date |
| Sample labelling, no store claims | Demo banner on Plan. "SAMPLE" tag on every dinner. "FICTIONAL" on demo prices. Store label is "for your notes, not a connection" |

UI: cream and forest-green palette (light and dark), serif headings, cards. SF Symbols tab bar, a Settings gear on every tab, keyboard "Done" buttons for number pads, and VoiceOver labels on the steppers, the budget field, pantry fields and checklist rows (picked-up state).

## Native tests (37 test methods)

- **EngineTests (11):**
  - the 8 agreed acceptance cases
  - pantry never double-used or valued
  - half-cent rounding
  - invalid input rejection
  - strict money and quantity parsing
- **PlannerTests (7):**
  - **matches 8 web planner results exactly**: status, dinner order, known subtotal, subtotal, missing items, overrun, combinations evaluated, used/left split and line count. The cases include 2p×5d $60 with and without pantry, 4p×7d, the $5 low budget (over by $7.83), exclusions, 8p×7d, and recorded mode with no prices and with rice only.
  - $0 budget keeps every dinner
  - an unknown price never counts as $0
  - variety before cost, and repeats when needed
  - exclusions
  - integer scaling
  - **150 seeded generated scenarios vs an independent brute-force oracle**
- **StoreTests (13):**
  - empty pantry on a fresh start
  - recorded mode with no fallback
  - price-entry rules
  - check-key identity
  - the QA-002 week rules: provenance, undated or unsized or future prices, dinner structure
  - snapshot isolation
  - round trip and future-dated current prices
  - invalid backups, including a fractional number
  - **importing a real web-app backup** (week total $19.32, as on the web)
  - corrupt-file recovery
- **AppModelTests (6):**
  - the optimisation claim disappears after a swap or pantry edit and returns on undo
  - invalid pantry blocks planning and is never saved
  - an invalid budget isn't saved
  - recorded-price date and size rules
  - saving a week, starting a new week, and atomic import
  - file persistence round trip

Results: these 37 and the 38 BUILD-003 tests pass on the Mac host through Swift Package Manager. None has run in a simulator.

## Honest gaps

- **Tests have not run in a simulator** (see above). Codex launched the pre-BUILD-003 app and checked its Plan screen, but BUILD-003 screens have not been seen running.
- Not run on a device. Simulator only, with `CODE_SIGNING_ALLOWED=NO`. A device needs your Apple team in Signing & Capabilities.
- No UI tests (XCUITest). Behaviour is tested at the model level.
- The same content limits as the web app:
  - 7 sample unvalidated recipes, with no cooking steps, nutrition or allergy screening
  - one product per ingredient
  - tax and fees aren't modelled
  - no live Walmart prices (see `WALMART-FEASIBILITY.md`)
- The "fewest unpriced items" fallback can choose the same dinner every night when few prices are recorded. This matches the web app.
- iPhone portrait only. No iPad layout.
- Dynamic Type works through system text styles, but I haven't checked the layout at the largest accessibility sizes.
