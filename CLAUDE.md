# Pantry Plan — Claude Code project instructions

Read HANDOFF.md first, then the referenced project and QA records. This is the existing Pantry Plan app, not a new project.

## Roles

The original arrangement was **Claude Code implements and Codex coordinates/reviews**. On November 4 the owner reported that the school network also blocks Claude and explicitly authorized Codex to take over ("looks like its just gonna be you"). Codex may implement the current continuation directly. Preserve existing app code and data. Do not attempt to bypass school network restrictions.

## Current phase: BUILD-006 native grocery flow

On November 5 the owner restored Claude Code access in Claude Desktop and asked Codex to paste the assignment using computer sharing. Claude Code implemented the Saved reuse UI in the existing Pantry Plan Code session; Codex owns the rest of the native flow, integration and validation. See BUILD-006.md and FLOW-006.md. No simulator, server, retailer signup, or paid app inference was run. Continue in the existing project folder; retailer and order access remain unresolved.

## Completed phase: BUILD-005 pantry context and actual store orders

Owner authorized Codex to implement saved pantry sharing with AI and a last/old orders page. Structured clarification: **only actual store orders**, never archived checklists or saved-week stand-ins. See BUILD-005.md for exact delivery and verification. Pantry is now a validated optional v1 request field; pending/reviewed drafts clear on changed or invalid pantry. Orders has Shop/Saved entry points, future provider-loaded list/detail states and an explicit unconnected shipping state with a verified external Walmart Purchase History link. No approved history provider, retailer login or API endpoint is configured. Order data stays in memory and out of backups/AI. Storage format and user data are unchanged.

214 Node tests passed; host Swift ran 86 with 1 existing E2E skip/0 failures, then the skipped native-client/gateway test passed separately with a nonempty pantry and fake upstream. Generic iOS build succeeded, jobs 2. Simulator remains off. Fresh generic Impeccable source review found no material source blocker but disposition is recapture, deferred by the owner's simulator prohibition; new rendered UI remains unverified. Ordinary-extension documenter comparison preserved DESIGN.md and design.json. Do not call the new screens visually approved or actual store history connected. No further runtime or implementation work until the next scoped request.

## Completed phase: IDENTITY-003 grocery identity retry

Delivery complete at bounded native QA scope. Final full independent review disposition ship; all four material findings resolved. See QA-IDENTITY-003.md, IDENTITY-003-DELIVERY.md and .impeccable/review/identity003-verdict.md. DESIGN.md and .impeccable/design.json define the implemented Summer Fruit Table system. Simulator must remain off per the November 4 instruction; preserve unrelated sessions. BUILD-005 above is the later authorized feature extension; this prior visual acceptance does not cover the new Orders screens.

The latest user instruction supersedes IDENTITY-002: retry Impeccable with a recognizable grocery identity for families, couples and single people, using fruit icons. Read IDENTITY-003.md and updated PRODUCT.md. The owner selected Summer Fruit Table via Build this; .impeccable/questions/258bab39.answer.json records summer/code. Native frontend implementation is now authorized. Read IDENTITY-003-SURFACE.md and its persisted surface brief before editing; Claude implements, Codex reviews/tests. Preserve Core/AppModel/gateway/storage/data. One bounded simulator-free build max 2 jobs; coordinator owns simulator QA. Finish review and actual design documentation are required after QA. The blue timetable was superseded before implementation.

## Superseded phase: IDENTITY-002 Impeccable exploration

The user explicitly invoked `/Users/nbrew/.agents/skills/impeccable/SKILL.md`, chose **Explore a different visual identity**, and confirmed **budget-conscious families**. PRODUCT.md records product truth. Future showcase workflow default is image-first; native app screens are code-led. The old visual world is an anti-reference for this redesign, not binding brand authority.

Current authorized implementation task is **previews only**: five self-contained 390x844 HTML composition sketches named by `.impeccable/questions/identity-002-options.json`, each under 200 lines, no JS/external dependencies. Native code, data and runtimes remain untouched until the owner chooses a direction. Read the craft floor and iOS reference before preview UI edits. The required seed assigned grounded candidate 5 (community timetable), acknowledged in IDENTITY-002-EXPLORATION.md; seed reference `seed:ea50424c98d8a8ed`. Codex owns the already-running local decision page and choice collection. Do not start another server or repeat the context command. After sketches, report and hold.

The forthcoming native build must preserve all product invariants, source/unknown/error states and existing actions. It requires light/dark/large-text simulator evidence, a fresh Impeccable finish review, verdict, and documenter-produced DESIGN.md plus .impeccable/design.json. A direction choice is pending; no replacement identity has been approved yet.

## Completed phase: FRONTEND-001 native redesign

User explicitly moved to frontend and selected **Create a new design now**. This supersedes the earlier requirement to wait for their Figma frames. Claude Code owns the native SwiftUI redesign; Codex coordinates, reviews, and verifies. Create FRONTEND-001.md describing final screen hierarchy, visual decisions, changed files and verification. Preserve backend/Core/AppModel math, contracts, storage formats, and user data. Do not claim backend acceptance: user reported one-shot live API test passed, but native AI request/review remains unverified. Walmart is still unconnected and its application unsent.

Delivery status: FRONTEND-001 implemented, reviewed and fixed. See QA-FRONTEND-001.md and latest PROJECT.md entry. Default-phone visual coverage passed; native localhost request/review also passed with an explicitly fake fixture (no paid inference). Further dark/large-type/VoiceOver/device testing remains open. All QA runtimes stopped. Hold new implementation until a new scoped user/coordinator task.

Redesign the complete native frontend as one coherent, polished grocery-planning app, not a token/color-only change. Prioritize a compact Plan overview with setup in an editor/sheet, an obvious AI request entry, readable meal review and ingredient changes, clear shopping/checklist progress, efficient pantry entry, and easy saved-plan/price/settings access. Keep all existing actions reachable and truthful price/source/unknown/error states. A new design is authorized now; no extra design-approval pause is needed. No fake live retailer data, invented recipe photography/nutrition/time ratings, or nonfunctional marketing UI. Preserve accessibility, Dynamic Type, dark mode, 44pt targets, keyboard dismissal and reduced motion. Use SF Symbols consistently. Native UI only; no web port, paid API calls, credentials, public deployment or account submissions in this scope.

Use a bounded simulator-free build and existing host logic tests as appropriate; no new tests for static visual styling. Coordinator may boot one simulator for short visual QA, then stop it. Do not leave runtimes or continuous builds/tests running. Preserve the unrelated Claude session. Read prior BUILD-003/QA-003 records for context, but their old hold/Figma instructions are superseded by this explicit assignment.

## Prior phase: BUILD-003 implementation

The user approved proceeding after the next-milestone proposal. Claude Code owns BUILD-003: validated retailer quote/product contracts, AI draft validation, a configurable server-side hosted AI provider/gateway and native client flow, tests with injected providers/fictional fixtures, and an unsent Walmart application draft. No real store approval or AI credentials are currently available. User asked about many users: hosted AI API is the primary production direction; home Qwen remains optional development/evaluation. Keep provider keys server-side and public deployment disabled until proper user authentication and operational limits are configured. Do not claim mocks or missing configuration are working live integrations.

Bounded changed-logic Node tests and a limited host-only Swift test run are allowed; no simulator, Xcode GUI, continuous tests, dev servers or model service left running. Wait for actual Figma frames before replacing the design.

BUILD-003 is delivered for coordinator QA; see BUILD-003.md. Wait for review or a scoped assignment before starting new scope.

User reported severe battery drain. Keep work bounded, avoid automatic runtime startup and clean up processes when finished. Their other Claude Code session is unrelated and must be preserved.

## Product invariants

- Dinner planner: 1–7 dinners for 1–8 people. Aggregate requirements, subtract pantry once, buy whole packages. Integer cents and whole base units.
- Preserve complete dinner coverage. Within budget prefer variety then cost; otherwise cheapest complete fully priced plan. Unknown prices never mean free.
- Demo prices are fictional; recorded prices start unknown, need package size/date, and never fall back to demo values. Walmart is only a user-chosen store label until approved live access exists.
- Fresh pantry empty. Swaps/undo, package-aware checklist identity, saved weeks isolated from later changes, atomic validated backups.
- Preserve all QA-002 fixes and existing meaningful tests.
- The pilot's 43 dinners (Nov 19, 2026; previously 6, then 25), AI-suggested dinners a household saves, and the older planner's seven recipes are unvalidated samples. No nutrition/allergen/guaranteed savings claims.
- Store quotes count only when confirmed for the exact store, fresh and from a trusted source. Sample and recorded values never enter store mode. Checkout stays unavailable until approved access exists.
- AI drafts pass validators and shopper review. Models never supply prices, products or totals, and a missing configuration shows "AI not connected", never canned text.
- "Cheapest" describes only the recipes actually searched.

## Guardrails and preferences

Keep actions within this project. No Apple/Walmart account creation, credentials, terms acceptance, purchases, public deployment, App Store submission, security changes or simulator erasure are authorized by the handoff. Do not change global xcode-select. Never leave servers, builds, tests or simulators running after work; if user is actively trying the app, explicitly identify the single process/device needed and stop it when they finish.

The user had planned to supply Figma screens, but later explicitly selected **Create a new design now** for FRONTEND-001. They may supply Figma designs later; do not block the currently authorized redesign on them.


## November 4, 2026 — simulator-off instruction

Owner requested continuation without running the simulator. Previous trial simulator stopped (or confirmed off) without booting anything. No simulator is authorized to start for continuation. Native visual evidence and final ship review already exist; further checks use files and bounded host checks only. Current frontend implementation and design documentation are complete at the QA scope, with existing AI/store and device-testing limits retained.
