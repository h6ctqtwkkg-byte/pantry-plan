# BUILD-003: store quotes and AI boundary

**Date:** November 2, 2026 · **Implementation:** Claude Code · **Status:** delivered for Codex QA, with the QA-003 review fixes below.

**Not working yet, by design:** no real store and no real AI model has been connected or called. Actual checkout is unavailable. All provider tests use fakes.

## What changed for a shopper

With nothing configured, which is the default, the app plans as before. Two small additions appear on Plan:
- **Suggestions from AI:** shows "AI not connected". With a local gateway set in Settings, it adds a request field, a Cancel button and a review list.
- **Store check:** shows "Not connected" and a disabled "Send to store" button with the reason.

## Architecture

```
SwiftUI app -> gateway (server-held key, limits, validation) -> hosted provider (Anthropic Messages API)
                                                              -> optional OpenAI-compatible server (home Qwen, dev only)
```

| Part | Rule |
|---|---|
| Shared contracts | `contracts/` holds the schemas and test vectors. The JS and Swift validators run the same vector files, so they can't drift silently |
| Store quote v1 | Exact store and ZIP, product and offer IDs, whole-unit package, integer cents, fetched and observed times, availability, order limit |
| Quote trust | Set by the app, not the quote. The shipping app trusts nothing, so a quote claiming to be live reads as `untrusted` |
| Readiness | Starts every product at an unknown price. Only a `confirmed` quote adds one, so sample and recorded prices can't enter. The budget confirms only if every item is confirmed |
| Meal draft v1 | Selects or adapts allowed recipes. Rejected whole, never repaired, for bad JSON, unknown IDs, wrong units or quantities, excluded ingredients, price or SKU fields, money text, or health and allergen claims |
| Review | Validated again on the device. The shopper keeps or drops candidates, then the ordinary planner and package math run |
| Search bound | At most 8 candidates, or 3,432 plans for 7 dinners. Status text says the result covers only the suggestions kept |
| Exclusions | Compare recipe ingredient IDs only. The app says this isn't an allergy check |
| Saved data | `aiRecipes` is written only when a plan uses an adapted recipe. Other data keeps its exact format. Quotes and the gateway address are not in backups |

### Why a managed API instead of a rented GPU server

Load, cost and latency are unknown and need measuring. A managed API costs nothing while idle and needs no servers to operate at unknown demand. A rented GPU bills whether or not anyone uses it, and adds operations work before there is any evidence of usage. This should be reviewed once real traffic and costs are measured. Nothing here shows the API is cheaper at every volume. The app doesn't depend on home PC uptime.

### Gateway limits

| Control | Default | Variable |
|---|---|---|
| Request body | 32 KB | `PANTRY_GATEWAY_MAX_BODY_BYTES` |
| Output tokens per call | 4,096 (cap 8,192) | `PANTRY_AI_MAX_OUTPUT_TOKENS` |
| Provider response | 256 KB; larger is an error | `PANTRY_AI_MAX_RESPONSE_BYTES` |
| Timeout | 45 s (cap 120 s) | `PANTRY_AI_TIMEOUT_MS` |
| Concurrent calls | 2 | `PANTRY_AI_MAX_CONCURRENT` |
| Requests | 10 per minute, 200 per day | `PANTRY_AI_REQUESTS_PER_MINUTE`, `PANTRY_AI_REQUESTS_PER_DAY` |

- **Models:** the server chooses. `PANTRY_AI_MODEL` must also be in `PANTRY_AI_ALLOWED_MODELS`. A request naming a model or URL is rejected.
- **Retries:** none, so one request makes at most one provider call.
- **Cancellation:** a client disconnect or timeout cancels the upstream call.
- **Spending:** these limits bound requests and tokens, **not dollars**, and counters reset when the gateway restarts. **Set a spend limit in the provider console before using a real key.**
- **Caching:** drafts are never cached, because they come from personal requests. No preferences or medical or allergen text is shared between users. Reusable non-personal recipe content could be cached later, but nothing is cached now.
- **Logs:** error codes only. No request text or credentials.
- **Public use:** fails closed. Any non-loopback bind stops at startup unless a per-user authenticator is supplied, and none exists yet. A shared secret isn't accepted, and the app accepts only a loopback gateway address.

## Local setup

Requires Node 20+. No install is needed. Nothing below has been run with real credentials.

**Hosted (primary).** You supply an Anthropic API key and a model ID from [Anthropic's model list](https://platform.claude.com/docs/en/about-claude/models/overview). Set a console spend limit first. Each request then costs real money.

```bash
PANTRY_AI_PROVIDER=anthropic PANTRY_AI_MODEL=<model-id> PANTRY_AI_ALLOWED_MODELS=<model-id> ANTHROPIC_API_KEY=<your-key> node gateway/main.js
```

**Local OpenAI-compatible (optional, development).** You supply the running server's URL and exact model name.

```bash
PANTRY_AI_PROVIDER=openai_compatible PANTRY_AI_MODEL=<exact-model> PANTRY_AI_ALLOWED_MODELS=<exact-model> PANTRY_AI_ENDPOINT=http://127.0.0.1:<port>/v1 PANTRY_AI_ENDPOINT_ALLOWLIST=http://127.0.0.1:<port> node gateway/main.js
```

Check the gateway, then stop it with Ctrl-C when you finish:

```bash
curl http://127.0.0.1:8787/v1/status
```

In the app, open Settings → AI connection and enter `http://localhost:8787`. Don't use `127.0.0.1`: since iOS 17, App Transport Security blocks plain HTTP to IP addresses by default. `localhost` hasn't been tried in the simulator yet.

**Device limits:** a simulator on the same Mac shares its loopback network with the gateway. A physical iPhone can't, because its loopback is the phone itself, and the app rejects LAN and public addresses. Phone use needs a deployed gateway with per-user sign-in, which needs separate approval.

## Tests actually run

| Check | Result |
|---|---|
| Node suite (`node --test "test/*.test.js"`) | **194 passed, 0 failed**: the prior 78 plus 116 new |
| `scripts/qa-generated.js` | PASS, 500 seeded scenarios |
| Host Swift logic (`ios/scripts/run-logic-tests.sh`, jobs 2) | **75 executed, 0 failed**: the prior 37 plus 38 new |
| End-to-end test in that run | Real Swift client → real gateway → **fake upstream stub**. Without `test/support/e2e-gateway.js` running it skips: still 75 executed, with 1 skipped (also run) |
| iOS type-check of all sources, including views (`swiftc -typecheck`, iOS 17 simulator target) | No errors |
| `gateway/main.js`, unconfigured, briefly | Printed "AI not connected"; refused `0.0.0.0`; stopped afterward |

The first host Swift run had one failure, an arithmetic error in a new test (792 instead of C(11,5) = 462). The test was corrected and the app code didn't change. **That run is the first recorded native test execution.**

Covered with fakes, a fake clock and fictional fixtures: valid draft through review to package basket; bad JSON, ingredients, units, exclusions and price injection; provider timeout and cancel; wrong-store, stale, unavailable and missing quotes never confirming a budget; the 7-recipe planner tests unchanged; web backup, saved-week and restore compatibility.

## QA-003 review fixes

| # | Finding | Fix | Regression |
|---|---|---|---|
| 1 | A draft could plan a recipe excluded after the request started | Each request records its people, dinners and allowed recipes. Any data change that alters them cancels the request or clears the review, and the shopper sees why. `applyAIDraft` checks again and leaves the existing plan alone on failure | Exclusion during a request (late reply ignored); exclusion after review (plan unchanged); people or dinners change; erase; unrelated edits keep the review |
| 1 | An old provider's reply could replace the current review | Changing or clearing the gateway cancels the run and clears its review. An invalid address changes nothing, and saving the same address keeps the review. Older runs can't overwrite newer ones | Gateway change and disconnect, each with a late reply; older reply after newer |
| 1 | Editing the meal request kept the old draft next to the new text | The context now includes the normalized request text, so an edit cancels a pending request or clears a review, and the existing plan stays. Restoring the old text doesn't bring the draft back. Spacing-only edits keep the review, and the app sends the same normalized text | Edit while pending (late reply ignored); edit during review; spacing-only edit and the text as sent |
| 2 | Adapted recipes couldn't be inspected before acceptance | Read-only "See what AI changed" disclosure: servings and original vs adapted quantities with units, including added and removed items. Labeled AI-adapted and unvalidated. No nutrition or safety claims | `adaptationRows` logic is tested. **The view is type-checked only** |
| 3 | The gateway accepted duplicate ingredient ids, duplicate recipe ids and an ingredient repeated within a recipe (confirmed by Codex calling the validator) | `validateDraftRequest` rejects all three, plus duplicate exclusions. Both meal draft validators return `invalid_context` for duplicate ids, and Swift's `encodeDraftRequest` refuses them. As hardening, it also checks exact key names and string ids; required-field checks may already have caught misnamed keys, so those are not claimed as a confirmed failure | 9 gateway cases with no provider call; JS and Swift context tests |
| 4 | The Anthropic call could follow a redirect with the API key | `redirect: 'error'`, matching the local adapter | Real local redirector: one call and nothing reaches the target |
| 4 | The native client buffered responses without limit | `GatewayMealDraftClient` streams up to 512 KB (`maxResponseBytes`) and cancels past that, whether or not the size is declared | URL stub: exactly at the limit, and over it with and without Content-Length |

Removing the redirect setting failed the redirect test. Removing the stale-draft clearing and the apply re-check failed 4 of the new stale-draft tests. Removing the request text from the context failed both request-edit tests. All were restored before the final runs.

One new test failed once in a full run: `testOlderResponseCannotReplaceNewerReview`. Its fake assigned replies by call order, and the two calls can arrive in either order. The app had correctly kept the newest request's reply. The fake now chooses from the request text. `AIFlowTests` then passed 8 of 8 repeat runs, and the app wasn't changed for this. After the request-text fix it passed 5 of 5 more.

**Walmart draft correction:** the use description had said in the present tense that a shopper picks a Walmart store. It now separates the existing local prototype (store label only, demo or recorded prices) from the planned flow that depends on approval. It is still unsent.

## Native AI trial launcher (prepared, not run with a key)

`scripts/try-native-ai.js` runs the gateway in the foreground with fixed limits, and makes no AI call by itself. See [NATIVE-AI-TRIAL.md](NATIVE-AI-TRIAL.md).

## Live wiring check (prepared, not run)

`scripts/check-live-ai.js` makes one bounded paid call only when the user runs it. Tests use fakes and the missing-key path. See [LIVE-AI-CHECK.md](LIVE-AI-CHECK.md).

## Not verified, and what it needs

| Item | Status | Needs |
|---|---|---|
| Anthropic adapter against the real API | Request shape comes from current docs and is tested only against a fake. The schema and model support are unconfirmed | Key, model ID, spend limit, one approved call |
| Local adapter against a real server | Untested; servers vary | User's host (Ollama, LM Studio or vLLM) and exact model |
| AI draft quality | Unmeasured | Real provider and an evaluation set |
| Real store quotes and cart | No access; no store adapter exists | Walmart approval, then the live-store proof in NEXT-MILESTONE.md |
| New Plan and Settings UI, including the adaptation disclosure | Type-checked, never seen running | Coordinator visual check |
| `xcodebuild` of the project | Not re-run under BUILD-003 | One bounded build |
| Simulator XCTest | Still stalls; not worked on | Separate assignment |
| Web restore of a native backup with an AI-adapted plan | Should be rejected whole, from reading `src/store.js`; not run. Other backups keep the format | QA check or a later web port |
| Web app UI | Not wired to these contracts, by the native-first scope. The JS validators are used by the gateway and tests | Later decision |

**Needed before any public release:** per-user authentication, explicit consent before sending requests to third-party AI (App Review Guideline 5.1.2(i)), a privacy policy, and vetted recipe sources. The app currently only warns not to include private details.

**Implementation choices to review:**
- The adapter uses plain `fetch` rather than Anthropic's SDK, because the gateway has no dependencies and installs were out of scope. The SDK is the usual choice if that changes.
- Anthropic's refusal `fallbacks` parameter is off, so a refusal doesn't silently run a second, possibly costlier model. Refusals show as an error.
- Store quote support exists only as a contract and validators. `StoreConnection` is set only by tests.

## Files

**New**
- `contracts/` (2 schemas, 2 vector files)
- `src/mealDraft.js`, `src/storeQuote.js`
- `gateway/` (`main.js`, `server.js`, `config.js`, `limits.js`, `prompt.js`, `providers/`)
- `test/contracts.test.js`, `test/gateway.test.js`, `test/support/e2e-gateway.js`
- `ios/PantryPlan/Core/StoreQuotes.swift`, `MealDraft.swift`, `AIGateway.swift`
- `ios/PantryPlan/Views/AIDraftViews.swift`
- `ios/PantryPlanTests/ContractVectorTests.swift`, `AIFlowTests.swift`, `StoreReadinessTests.swift` (`AIFlowTests.swift` has the QA-003 regressions)
- `WALMART-APPLICATION-DRAFT.md`, `BUILD-003.md`

**Changed**
- `ios/PantryPlan/App/AppModel.swift`, `PantryPlanApp.swift`
- `ios/PantryPlan/Core/Store.swift`, `Planner.swift`
- `ios/PantryPlan/Views/PlanView.swift`, `BasketViews.swift`, `WeeksSettingsViews.swift`
- `ios/scripts/run-logic-tests.sh` (`--jobs 2`), `ios/IOS-BUILD.md`
- `NEXT-MILESTONE.md`, `CLAUDE.md`

**Not changed:** `PROJECT.md`, `QA.md`, `QA-002.md`, `HANDOFF.md`, web app source and UI, existing tests.
