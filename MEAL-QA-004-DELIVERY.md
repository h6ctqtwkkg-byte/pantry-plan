# MEAL-QA-004 delivery — November 4, 2026

Historical checkpoint. The later BUILD-005.md implements the pantry-context follow-up and updates the evaluation scenarios; use that record for current behavior. Evidence in the original results folder records this earlier checkpoint.

Codex implemented directly after the owner authorized taking over because Claude is blocked on the school network. No network restriction was bypassed. Walmart signup is deferred, with no account/application submitted.

Added an offline evaluation tool with 12 synthetic shopper scenarios, hand-written sample responses, sanitized reports, strict input handling and a human-review rubric. It reuses the existing JavaScript draft validator and deterministic planner. It distinguishes schema success from named preference failures, missing responses, capability gaps and unevaluated meal quality. No provider calls are implemented in this tool.

## Changed files

- `evaluation/meal-cases.js`: exact synthetic contexts and separate local budget/pantry inputs.
- `evaluation/evaluate-meals.js`: response validation, scenario expectations and temporary whole-package planning.
- `evaluation/fixtures/demo-meal-responses.json`: clearly labeled synthetic responses.
- `scripts/evaluate-meals.js`: offline demo, request export and saved-response evaluation; input capped at 1 MiB.
- `test/meal-evaluation.test.js`: 15 meaningful checks, including a schema-valid but preference-violating response, a valid but implausible quantity, unknown prices, zero budget, pantry aggregation, malformed/missing responses and CLI behavior.
- `evaluation/README.md`: invocation, case matrix, human-review rubric and current limitations.
- `package.json`: `evaluate:meals` shortcut.
- Coordination records: `CLAUDE.md`, `MEAL-QA-004.md`, `PROJECT.md`.

## Verification

- Focused evaluation tests: **15 passed, 0 failed**.
- Full Node suite: **209 passed, 0 failed, 0 skipped**, about 2.2 seconds. Existing gateway tests use fake upstreams and temporary loopback listeners. The first sandboxed attempt could not bind localhost (`EPERM`); it was stopped, then the bounded fixture-only suite passed with the needed local-listener permission. No school access control or external destination was bypassed.
- Demo: **12 automated checks passed**, **3 capability-limited scenarios**, **12 require human review**, real meal quality **not evaluated**.
- Initial focused run caught a URL-encoded space in a test's spawned CLI path. The test now uses `fileURLToPath`; final focused and full suites pass.
- Evidence saved under `evaluation/results/`: synthetic demo report, request contexts, final Node output and protected-file comparison.
- No native logic or UI changed, so no Swift build, host Swift rerun, simulator or Xcode GUI was needed. Self-review and negative fixtures were used; no independent reviewer is claimed.

## Product findings and next priority

1. **Saved pantry is missing from AI context.** The existing model request includes the shopper's text, household, dinner count, allowed recipes, ingredients and exclusions, but not structured pantry quantities. The basket engine still subtracts pantry correctly. A future scoped change should make pantry-aware suggestions real, rather than relying on shoppers to retype their pantry.
2. **Cooking usefulness is unmeasured.** The seven recipes are unvalidated samples without cooking instructions or verified times. A legal adaptation can have impractical quantities. This tool identifies where human review is still required; it does not fix or validate recipe content.
3. **Live native AI and retailer access remain separate gaps.** The owner previously reported a successful API wiring test, and native fixture round-trip evidence exists. This work adds no paid/live evaluation, real store prices or cart connection.

The next product implementation priority is structured pantry context through the existing AI boundary, with request invalidation on pantry changes. It requires an explicit contract/version and privacy review of what is sent, plus fake-only regressions before another bounded live evaluation. No such contract change is included here.
