# BUILD-005 — pantry-aware AI requests and actual Orders

Implemented by Codex on November 4, 2026, after the owner authorized direct development because Claude is blocked. The owner requested connecting saved pantry quantities to AI and adding old/last order history, then clarified **only actual store orders**. The simulator-off instruction remains in force.

## Result

AI requests include each positive saved pantry quantity, its known ingredient id and exact unit. The gateway validates the list and sends it as distinct model context. The prompt asks for full recipe requirements and leaves pantry subtraction to the deterministic engine. A pantry edit, removal or invalid typed value clears pending/reviewed suggestions, and late responses cannot overwrite the new state. Equivalent quantity formatting and unrelated checklist edits preserve the review. Invalid pantry amounts prevent a request.

Before sending, the composer names the shared household/dinner/pantry inputs and lets the shopper inspect exact pantry quantities. Prices, products, keys and store orders are not included. Requests are still made only when the shopper taps Get suggestions; no background inference was added.

Orders is a native push from the Shop history icon and Saved → Store order history. The shipping state is explicitly unconnected, with a verified external Walmart Purchase History link. A future approved provider can supply the latest order, previous order list and read-only item details. Missing amounts stay unavailable, store totals are never recomputed from sample prices, and fixtures are visibly labeled test data. No actual order provider, retailer login or guessed API endpoint is configured. Real order synchronization remains blocked on supported access; see ORDER-HISTORY-ACCESS.md.

Orders remain in memory and are absent from backups and AI requests. Plans, checked shopping lists and saved weeks never create orders. Native storage format, existing user data, pricing engine, package math and visual tokens are unchanged.

## Contract and implementation

The meal draft **output remains v1**. The request gets a backward-compatible optional `pantry` array: omitted means no pantry context was supplied by an older client; `[]` explicitly means nothing is recorded. Entries require a known unique ingredient id, matching unit and positive integer quantity up to 10,000,000 base units. Native encoding validates saved quantities, omits zero values, sorts ids and includes pantry ingredients even when they are outside the chosen base recipes. Request schema: contracts/meal-draft-request.v1.schema.json. Existing gateways must be restarted from this updated project before testing the new app.

Key files: src/mealDraft.js, gateway/prompt.js, ios/PantryPlan/Core/AIGateway.swift, App/AppModel.swift, new Core/OrderHistory.swift and Views/OrderHistoryView.swift; UI entries/disclosure in Views/ShopPantryViews.swift, WeeksSettingsViews.swift and AIDraftViews.swift. The offline evaluation pack now includes structured pantry and a pantry-saved scenario; real meal quality stays not evaluated.

## Verification

- Full Node suite: **214 passed, 0 failed/skipped**, using fake providers and temporary loopback listeners only.
- Full host Swift suite: **86 executed, 1 skipped, 0 failures**. The skipped test was the existing native-client/gateway fixture test, which needs an explicit helper.
- That test then passed separately with **1 executed, 0 skipped/failed**, using a nonempty pantry through the real native client → real local gateway → fake upstream. Basket verification confirms 200 g pantry usage. The helper was terminated afterward.
- Existing adaptation round-trip now verifies a 500 g full rice requirement minus 300 g owned equals 200 g to buy, with one package, so pantry is not subtracted twice.
- Native order-state tests cover nil-provider truth, source totals vs item sums, missing totals, sorting, empty state, stale account replies, disconnect, cancellation/timeout, invalid data and absence from backups.
- Generic iOS build: **BUILD SUCCEEDED**, two jobs, unsigned development build. No simulator installation, boot, launch or native UI capture occurred.
- Final read-only simulator status reported no booted devices. The one-shot fixture gateway was terminated and waited for in a `finally` block after the passing native gateway check; no continuous runner or app AI service was started.
- Protected-source comparison: 28 baseline files checked; only the four intended existing request/context files changed (gateway prompt, JS validator, native request encoder and AppModel). The native storage format, sample data and pricing/planning engine files match their prior hashes. New Orders model/view/test files are additional files outside that older baseline.
- Fresh generic Impeccable finish reviewer found no material source blocker. **Disposition: recapture**, deferred under the owner's simulator prohibition. New rendered light/dark/Dynamic Type, VoiceOver and interaction verification remain unperformed. Prior identity screenshots were used only as incumbent-system evidence.
- Fresh generic documenter compared the extension to the existing system and preserved DESIGN.md plus .impeccable/design.json. These substitute agents were used because the harness does not expose the shipped named roles. Exact reviews: .impeccable/review/build005-source-verdict.md and build005-documentation-check.md.
- Logs and final synthetic evaluation reports are saved under ios/build/logs/build005-* and evaluation/results/build005/. Old MEAL-QA-004 reports are historical, not overwritten.

The first sandboxed host Swift attempt could not write compiler caches; the permission-enabled bounded host run passed. No paid provider/retailer call, public deployment, signup submission, credential read or network-control change was made. Actual AI response quality and actual store history remain unverified integrations.
