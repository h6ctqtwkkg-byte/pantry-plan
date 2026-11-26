# Pantry Plan household pilot guide

**November 28 and December 5, 2026.** Use the same iPhone build across both sessions. Watch how the household decides, shops and cooks. Record a household code, elapsed time, wrong turns and any help given. Ask permission before recording a quote. Keep names, account details, payment information and receipt images out of the session notes.

## November 28

| Scenario | Say this to the household | Observe |
| --- | --- | --- |
| Three dinners | “Plan three dinners for the people you usually cook for.” | Where they look for the number of dinners and people. Time from opening the app to an accepted plan and usable list. |
| Accept a suggested week | “If you’d cook these dinners, move on to the groceries.” | What they check before accepting. Ask them to explain the price in their own words. |
| Replace one meal | “Change one dinner you wouldn’t cook.” | Whether they find Swap, recognize the meal being replaced and understand the impact on the week. Try Undo once. |
| Cheaper week | “Keep the same number of dinners and try to spend less.” | Their first attempt. Whether they can tell which plan is cheaper and what the estimate represents. |
| Food at home | “Tell the app you already have some rice or eggs.” | Whether they enter the amount, see it deducted and know when they still need a pack. |
| Shopping | “Use this list to find the first three groceries.” | Whether the unit, pack count and checked state are clear. Use a practice list unless the household chooses a real trip. |

Use **Household** to enter a real budget for the practice trip. Example prices are fictional. Any volunteered retailer subtotal belongs in a separate field with its store and time. Keep the household in control of the retailer app and stop the observed handoff before checkout.

## December 5

| Scenario | Say this to the household | Observe |
| --- | --- | --- |
| Return and plan seven dinners | “Start another week and see if you can make it seven dinners this time.” | Whether they start without a reminder and finish within 60 seconds. Check that household size remains and unconfirmed leftovers need review. |
| Missing groceries after pickup | In a practice week, say “The cheese didn’t come home.” | Whether they choose **Confirm what came home**, reduce cheese to zero and understand what remains short. |
| Change dinner after shopping | “Make something different tonight with the groceries you’ve got.” | Whether they distinguish options that leave the rest of the week in place, options changing two dinners and options requiring a trip. |
| Previous meals | “Find a dinner you cooked last week.” | Whether they reach Previous plans and can explain the dinner marks. |
| Your own dinner | “Add a dinner you regularly make. Take a photo of a recipe card if you have one.” | Whether the camera prompt makes sense, they can add groceries and amounts, and they can reopen the recipe photo in Cook. |

Use a practice account or a consenting household’s phone. Record whether each run was a real trip, a simulated pickup, or a checklist practice. For the phone checks, confirm the camera and Photos paths, permission denial and recovery, zooming the recipe photo, VoiceOver reading order, large text, waking up without network access, and real pairing on the household’s Wi-Fi. Record the iPhone and iOS version.

## Debrief

- What did you expect to happen after you tapped that?
- Where did you have to guess?
- What grocery quantity, package or price would you verify before relying on this list?
- Which dinners would you cook again? Which would you skip, and why?
- What would have made you plan this week the usual way?
- When would you reach for this again without a reminder?

| Household / date | Scenario | Completed unaided? | Time | First hesitation or error | Help given | Follow-up |
| --- | --- | --- | --- | --- | --- | --- |
|  |  |  |  |  |  |  |

Automated tests cover servings, package arithmetic and protected stock. Simulator fixtures show the screens with known inputs. The pilot records observed household behavior and hardware checks when those sessions occur.

## Pilot build and evidence

Use the local Git tag `pantry-plan-pilot-2026-11-26` (`c113d41`) on both dates. It contains the Finder, the 67-dinner catalog, sample food photos with credits, and the fork-and-plate icon. The build and test logs are under `ios/build/PilotRollout/`. Keep later navigation and grocery changes in a comparison build so we can tell which version a household used.

The pilot’s signed development archive is `ios/build/PilotRollout/PantryPlan-Pilot-Signed.xcarchive`. The verified Apple Distribution export is `ios/build/PilotRollout/PilotDistribution/PantryPlan.ipa`. The export is local and App Store Connect upload is pending.

Start with an uninterrupted fresh-install run. Then install the candidate over an existing test plan and verify the household settings, chosen dinners, pantry amounts and item checks. On a physical iPhone, also check VoiceOver reading order, the largest usable text setting, reopening offline, and recipe photo access with camera permissions allowed and denied. The simulator can rehearse the flow. Record physical-device observations separately.

For the first real grocery trip, record the planned count, cart count and received count by package. Compare a store subtotal only after verifying the same store, pack size and groceries. Use the shopper’s own account under their control and stop the observed session at cart review. If the household elects to shop or order, follow up on what actually came home and whether they could cook the next dinner.

The local progress summary in the comparison build is optional under **Help and more → Household pilot**. Ask participants to choose whether to turn it on and share the aggregate counts. Use one household code per participant and log the build, wrong turns, prompts and notes separately. Suggested decision targets for five households are four reaching a usable list without help and three returning for another week. The small cohort guides follow-up work.
