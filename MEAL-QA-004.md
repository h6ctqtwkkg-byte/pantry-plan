# MEAL-QA-004 — AI meal evaluation groundwork

Assigned November 4, 2026. The owner subsequently authorized Codex to implement directly because Claude is also blocked on the school network. This supersedes the earlier coordinator-only role for this continuation. Walmart signup is deferred. Do not bypass the network restriction.

## Scope

Read CLAUDE.md and the latest PROJECT.md entries. The Summer Fruit Table native frontend is complete at its documented review scope. Do not redesign it. Keep the simulator and Xcode GUI off. This assignment supersedes the implementation hold only for the bounded evaluation work below.

Create a small, repeatable evaluation pack for the existing AI meal-draft flow. It must distinguish successful API/schema wiring from useful dinner suggestions. This is groundwork for a later owner-run real-provider evaluation, not evidence of real model quality.

1. Inspect the existing prompt, shared contracts, draft validators, native apply/review flow and fixtures. Reuse the real request builder and validator where possible. Report any substantive correctness gap; do not invent a new meal-generation architecture.
2. Define about 10–12 stable, synthetic shopper cases spanning one person, couples, families, 1 and 7 dinners, known ingredient exclusions, pantry preferences, a request outside the small sample library, and malicious requests for fabricated prices. Separate machine-checkable expectations from human judgments. Missing cooking-time/cooking-method/recipe data cannot support a claim that a request was fulfilled. Budget and pantry math belong to the deterministic engine, never the model.
3. Implement a dependency-free offline evaluator that reads explicitly supplied draft responses, validates them against each case's exact context, and produces a sanitized per-case report. By default it must have no provider calls, credentials, server, or network access. Real-model semantic quality must remain "not evaluated" when responses are synthetic. A deliberately invalid result should fail appropriately. Do not treat a valid schema alone as preference satisfaction.
4. Add meaningful fixture-based checks for the evaluator's distinctions and failure behavior. Do not duplicate the existing broad contract suites or add tests for static docs. If a confirmed existing defect is found, make the smallest justified fix with a regression and document it separately. Preserve existing user data, math, price provenance, allowed recipe boundaries, storage format and native UI.
5. Write a concise delivery record with invocation, actual checks run and remaining gaps. Provide a later manual-review rubric for request relevance, adequate complete dinner coverage, practical quantities and repetition, with explicit unsupported-data cases. No live invocation should be automatic or require entering keys into project files.

## Constraints

- No paid app API calls, key/clipboard/history reads, account/signup actions, retailer requests, public deployment or scraping.
- No simulator, Xcode GUI, continuous tests, dev servers or background model service. Bounded Node checks only; run host Swift checks only if native logic actually changes, max 2 jobs.
- No app feature expansion, recipe-content claims, health/allergen assurance, new packages or UI changes. Keep fixtures clearly fictional and sample recipes unvalidated.
- Work only in this existing local project. Preserve unrelated sessions and user changes. Do not commit, push or change global settings.
- When finished, report actual file changes and check results, then stop. Review the evaluator against negative fixtures; do not describe self-review as independent review.
