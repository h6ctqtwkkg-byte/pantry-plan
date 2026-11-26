# Pantry Plan product improvement sprint

Started November 25, 2026 at 9:17 p.m. Central. The verified local candidate is ready for physical iPhone and household testing.

## Starting point

- Branch `pantry-plan-baseline`, commit `f2aefbe`. The working tree already contained after-shopping source, pickup tests and research. The baseline includes those changes. The existing edits were recorded separately before implementation.
- The shipping SwiftUI entry point is `KitchenHome` → Plan, Shop and Cook. The detailed planner remains available in Help and more. This sprint targets the shipping entry point.
- `SundayPilot` holds 43 sample dinners on a 46-grocery catalog. The whole-basket engine scales, combines and deducts pantry food before rounding to packages. The planner bounds its search. Walmart item matching and sends are separate from illustrative prices. The JS gateway also supports Kroger quotes.
- Dinner discovery starts empty, is reachable below the main dinner list, and depends on a Haiku connection. Manual selection requires browsing a catalog. Swap already has deterministic basket deltas but scans many grouped alternatives. Plan starts with five choices and repeats its Shop action above and below the dinners.
- Shop puts prospective leftovers above the first grocery row. After-shopping already records received packages, retains a shopping basket and checks alternatives against cooked and future portions. Editing the plan outside that flow can invalidate pickup.
- Review material includes the project records, native design specification, household pilots, Saturday text test, meal-portions review, information design and submission rehearsal. Prior simulator captures are historical. Pilot observations are pending.
- Fresh iPhone 17e on iOS 26.4, with baseline screenshots in `captures/sprint-2026-11-25/before/`. Captured Plan, Shop, Cook, discovery, manual picker, Household and Help and more from the baseline app. Inspected those screenshots.
- Node baseline: 228 passed. Full-Xcode toolchain host Swift baseline: 197 executed, 1 existing skip, 0 failures. The standalone Command Line Tools lack XCTest. Native simulator build for testing succeeded with Xcode 27 beta. Simulator XCTest in progress.

## Design decisions

Keep Ink and Saffron and the existing three modes. Place a local dinner search above the plan list. Begin with a few choices and show sample-price effects for the whole existing basket. Keep AI generation explicit and secondary. Preserve the pickup basket and cooked quantities through cooking alternatives. Add recipes in reviewed batches from the existing grocery catalog.

## Next action

Implement ranking and bounded plain-language requests for individual dinners and a complete week. Exercise the changes with a fresh household, an established plan, a full week and a pickup fixture.

## Implementation checkpoints

- Dinner discovery opens with local recommendations. It supports sampled time, ingredient filters, household preferences and package-aware basket deltas. Whole-week requests show a preview and require an explicit apply. The first 8 discovery regressions passed.
- Commit `70b24e9` adds 24 dinners and moves all cooking instructions into the logic harness. The 67-dinner catalog check passed for all serving counts and mapped package quantities. The expanded catalog exposed a search-pool regression that dropped a familiar starter recipe from some under-budget weeks. The candidate pool now carries the familiar starter preference into its bounded search.
- A visible **Add your own** entry opens the custom dinner editor. Its optional recipe reference photo supports the system camera and Photos picker. The image stays in the app’s protected storage and opens in a zoomable reader in Cook. The finished-dish photo still has its own storage.
- Shop now places aisles before leftover detail and offers pickup confirmation. After-shopping work preserves original packages and reserves the ingredient amounts in effect when pickup or a replacement was confirmed. It shows zero-buy, two-meal changes and additional grocery requirements.
- Starting a new week now archives dinner names, cooked marks and the sample basket estimate for Previous plans. Current week backups carry this optional history.
- Xcode simulator test-host connection fails to start because Device Service Hub cannot connect. The same logic suite executes with the host harness, and the iPhone app launches using simctl. Device Hub screenshots are available. A coordinate tap returned `noWindowsAvailable`, so simulator snapshots will be labeled by how they were produced.

The closing review used isolated iPhone simulator fixtures for three- and seven-dinner plans, missing groceries and a saved recipe photo.

## Final local verification

| Check | Result |
| --- | --- |
| Native Swift logic suite | 218 tests passed with the loopback fake-upstream gateway active. The original optional gateway test executed. |
| JavaScript suite | 228 passed. |
| Independent basket oracle | 500 seeded scenarios passed. |
| Native build | Debug for iPhone simulator, test bundle for iPhone simulator and unsigned Release for physical iPhone built with Xcode 27 beta. |
| Simulator visual review | Plan, Shop, Cook, settings, manual picker, dinner results, full-week previews, missing groceries, custom dinner and the saved photo reader. Reviewed dark mode and the largest Dynamic Type setting. |
| Simulator XCTest execution | Test-host setup blocked on both iOS 26.4.1 and 27.0 by Device Service Hub. The simulator app launched, and the host suite exercised independent app logic. |
| Performance | The existing seven-dinner benchmark with the maximum number of custom dinners reported about 0.24 seconds on the Mac host. |
| Recipe audit | 43 original recipes reviewed, 24 added. Scaled package and temperature checks cover all 67. The final oven-step wording was rechecked with the two catalog tests. Physical cooking and timed recipe checks remain. |

The shopping checklist retains a tick when its exact grocery and pack quantity match the revised list. An earlier cart subtotal, quote or prepared link belongs to its original list. Sending a cart no longer advances Plan to Cook on its own. A timestamped record is still saved for the existing resend prompt. The photo path stores a separate, zoomable reference image and preserves the finished-dinner photo.

## Recovery and next actionable work

- Build and run from `ios/PantryPlan.xcodeproj`. Build and raw test logs are in `ios/build/SprintEvidence/` on this checkout. The checked-in captures have their own index.
- The catalog commit is `70b24e9`. Integrated app work is `464a689`, including the already-present pickup workflow it builds on. Unrelated working-tree research and prompt changes were preserved. All commits are local.
- Continue with the camera and Photos permission checks, VoiceOver order, and live Haiku pairing on an authorized iPhone. Then collect actual household notes with the November 28 and December 5 guide. A live retailer handoff requires a shopper-controlled test.
- Further catalog growth should follow the kitchen checks and the dishes households ask for. Improve support for dated dinners and ingredients whose presence cannot be inferred from a packaged product’s name.
