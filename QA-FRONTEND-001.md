# Native frontend redesign QA

Implementation owner: Claude Code. Coordinator/reviewer: Codex.

Status: implemented by Claude Code; coordinator default-phone visual/code review passed after the fixes below. This is a frontend milestone, not full accessibility or production-release acceptance. User explicitly selected a new design now; earlier Figma wait is superseded.

## Review targets

- Plan: compact summary; setup editor; household/dinners/budget validation; allowed recipes; regular planner; reachable AI composer; cancel/error/review/select/apply; quantity/serving changes; swaps and undo; basket details; shopping handoff; save and new-week confirmation.
- Shop: item identity/package counts/source/known subtotal; unknown prices; checklist toggles; progress; pantry-covered/empty states.
- Pantry: quantity units/errors; keyboard Done; search/filter must not hide existing quantities or errors permanently.
- Prices: demo/recorded switch; no fallback; package/date/store editing, clear, validation and keyboard dismissal; reachable from all old price actions.
- Saved: save, open isolated snapshot/checklist, delete confirmation.
- Settings: gateway save/errors/disconnect, honest optional hosted AI description, store label, backup/export/restore/erase confirmations.
- Visual: default phone, compact phone/large text if feasible, dark mode, source labels, button/field sizing, keyboard/scroll/sheet navigation, disabled state.
- Scope: compare backend/data hashes against `ios/build/logs/frontend001-before.json`; no schema/math/provider changes intended.

## Runtime boundaries

No paid provider calls, credentials, Walmart submission or hosting for redesign QA. Native AI network round trip remains unverified from the prior trial. Simulator XCTest has a known tooling stall; use bounded build and existing host logic tests, then short single-simulator visual inspection. Stop owned QA runtimes afterward.

## Findings and fixes

| Principle | Severity | Location | Before | After | Why |
|---|---|---|---|---|---|
| Preserve usable layout | HIGH, resolved | `Views/PlanView.swift`, week summary | Budget layout priority squeezed People/Dinners into blank narrow pills in actual default-phone rendering | Equal-column custom Layout measures natural content, falls back to full-width rows when it does not fit; final screenshot shows People5/Dinners7/Budget$100 clearly | Core planning inputs must remain visible |
| Explain state in text | HIGH, resolved | `Views/BasketViews.swift`, `PlanView.swift`, `ShopPantryViews.swift` | Unknown subtotal displayed only as `$0.00+` or `$20.00+` | Visible known/incomplete wording; Shop headline says Total incomplete with missing-item count; shopping bar stacks if necessary | Unknown prices must never look like a complete/free basket |
| Identify editable fields | MEDIUM, resolved | `Views/Theme.swift`, `AIDraftViews.swift`, `ShopPantryViews.swift` | Near-identical field/surface fills without a visible edge | Shared1pt edge and error treatment on custom input fields; cards remain borderless | Editable controls should be identifiable |
| Consistent nested surfaces | LOW, resolved | `Views/Theme.swift` | Inner12/outer20 with16pt inset | Inner8, outer24 at16pt inset | Concentric geometry is consistent |

## Verification actually completed

- Read all rewritten frontend routes/actions, plus the final follow-up changes. Compared32backend/data file hashes: all unchanged, including Core, AppModel, gateway, contracts, web source and sample data.
- Confirmed final `xcodebuild` log has BUILD SUCCEEDED, after the final metric-layout source change (`ios/build/logs/frontend-build.log`). Installed the final build and launched on iOS27 iPhone17Pro, PID37708.
- Confirmed host log:75executed,1skipped,0failures. Host tests do not cover views. The skipped test requires a separate gateway harness. No static-style tests added, no Node rerun because JavaScript was unchanged.
- Visually inspected default/light Plan, pinned shopping bar, Edit Week controls, Shop/checklist, Pantry grouped quantities and input boundaries, Saved empty state, Prices demo/recorded sheet, AI composer and disabled-empty action. Prices opens from Plan and Shop; restored original demo mode after checking recorded-price state.
- Toggled first shopping item and saw1of16/progress/strikethrough update, then restored it to0of16.
- Recorded-price mode with no entries visibly shows Total incomplete, `$0.00 known`,16of16without a price, and No price per item. No demo fallback was displayed.
- Independently calculated custom input-edge contrast: light3.72:1against white and3.38:1against field fill; dark3.78:1against surface and4.20:1against fill. These are calculations from tokens, not screen color measurements.
- Ran one temporary local gateway using a fake key, fake upstream function, and model label `frontend-fixture-not-ai`. The real iOS client reached `http://localhost:8787`, gateway validators and native validators accepted a deliberately labeled fixture, and the new review UI rendered its candidate/keep toggle/action. Opened See what AI changed and verified the expanded warning and servings row. No external AI call occurred. Did not apply the fixture to the user's plan. Cleared the transient fixture request/review afterward.

## Not verified

Dark-mode rendering, large Dynamic Type, compact-phone rendering, VoiceOver traversal, every keyboard/scroll case, full expanded ingredient list below the fold, saved-week populated/detail/delete interactions, price-editor save/clear, backup/restore/erase and actual hosted AI response in the native app were not exercised in this pass. Their routes/actions were read in code, and existing host tests cover underlying data behavior. No claim of full accessibility QA, live AI quality, real-store prices, cart handoff or checkout.

The native local network path is now verified with a fixture, superseding the prior localhost/ATS uncertainty; no transport-security exception was needed. This does not establish a paid hosted-provider round trip from the app.

## Cleanup and disposition

Stopped fixture server PID37929; verified no listener on8787/5173. Shut down the only QA simulator; `simctl list devices booted` empty. Device Hub quit, no build/test processes remain. Claude stays running as requested, with unrelated session preserved.

**Approve the implemented/default-phone frontend milestone within the inspected coverage.** No unresolved HIGH finding in that coverage. Keep the unverified cases above open for subsequent device/accessibility testing.
