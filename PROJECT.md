# Grocery Budget App

Updated: November 5, 2026

## Working agreement

The user asked Codex to lead the project and work with Claude. Codex assigns scoped tasks, reviews evidence and deliverables, and determines the next checkpoint. Claude performs assigned research and implementation. The user prefers a self-serve consumer product with no sales conversations.

Claude conversation: https://claude.ai/chat/d3a48b87-f0a9-4760-8f38-dcc7c393304e

Current native checkpoint: [BUILD-006](BUILD-006.md) implements the shorter dinner-to-list flow and saved plan reuse. Codex sent the reuse assignment to the existing Pantry Plan session in Claude Desktop's Code tab; Claude Code implemented it and Codex reviewed and built the app. The simulator remains off.

## Product hypothesis

A phone-friendly grocery planner that turns a household budget, existing pantry quantities, and meal preferences into a practical meal plan and a basket priced by whole packages. Optional user-selected protein preferences may be useful for the initial fitness-oriented audience.

This is an unvalidated hypothesis. Existing meal-planning competitors already cover many proposed features. Market size and advertised competitor subscriptions do not establish demand for this product or profitability.

Initial platform hypothesis: mobile web app, becoming installable as a PWA. Decide native iOS/Android investment after evidence of repeat use.

## First scope

A small local demo using clearly labeled fictional prices and unvalidated sample recipes. About 6–10 recipes and a small ingredient catalog, exact basket math, pantry subtraction, meal swaps, and a shopping checklist. No promise of live prices, full-week nutritional adequacy, medical suitability, or proven savings.

The first demo tests usability. Real local price accuracy, repeat use, and willingness to pay require separate experiments. A large app build is not the first milestone.

User-selected first store: **Walmart** (confirmed November 1, 2026). Kroger is background research, not the chosen launch store.

## Task board

| ID | Owner | Status | Acceptance criteria |
| --- | --- | --- | --- |
| PM-001 | Claude; reviewed by Codex | Accepted for sample-data demo | Evidence reviewed; live integration conditions and competitive advantage remain unresolved. Search snippets are provisional evidence. |
| BUILD-001 | Claude | Accepted | Static mobile prototype delivered, with 7 sample recipes, engine, tests, checklist, and local server. |
| QA-001 | Codex | Passed after targeted fixes | 28 implementation tests, 500 independent generated scenarios, and manual browser review at 375×812. Whole-package purchase wording corrected and verified. See QA.md. |
| VALIDATE-001 | Claude research; Codex review | Research checkpoint accepted; live access unresolved | Walmart OPD documents localized prices and availability. Access and permitted use remain pending; no live integration or account application. |
| BUILD-002 | Claude implementation; Codex review | Accepted local app release | Automatic complete dinner plans, household scaling, budget-aware package math, repeatable shopping weeks, recorded-price mode, installable/offline app shell, and responsive product UI. |

## BUILD-002 authorization and scope

On November 1, 2026, the user reported talking with people who found the idea useful and explicitly requested building the app. Treat this as qualitative user-reported interest and authorization to proceed, not measured retention or willingness to pay.

Codex assigned Claude a complete local-first PWA implementation. The product plans 1–7 household dinners for 1–8 people. Automatic planning must cover the full selected dinner goal, price whole packages after pantry subtraction, handle repeats and scaling, prefer variety within budget, and show an honest complete-plan overrun when no fully priced plan fits. Unknown prices may never count as free.

Include saved shopping weeks, per-week checklists, editable dated observed prices distinct from fictional demo prices, local backup/restore if feasible, installation guidance and offline caching of public app assets only. Walmart live access remains unresolved. No third-party account, terms acceptance, purchase, credentials, or live integration is part of this build. Continue the existing local workflow and prepare a deployable app; phone installation requires HTTPS hosting or a local development environment on the same device.

Claude owns implementation files and BUILD-002.md; Codex owns this record, QA.md, and independent acceptance checks. Existing prototype engine behavior and its meaningful tests must stay valid.

## Initial review corrections sent to Claude

- Remove unsupported assumptions about the founder's SwiftUI expertise, existing video pipeline, hours, and budget.
- Replace an 8–12-week pre-test build with a demonstrable first slice.
- Prefer official technical documentation and primary product descriptions. Do not treat undocumented competitor features as absent.
- Correct the example where a $41 budget was proposed for a fictional $41.10 minimum.
- Label incomplete meal coverage explicitly; a partial basket is not a full week of food for two people.
- Avoid categorical claims that competing AI tools cannot access current information or retain preferences.
- Keep exact arithmetic, unit conversions, package quantities, and constraints in ordinary code.

## Independent evidence checked by Codex

Checked November 1, 2026:

- USDA FoodData Central's official API guide states its data are public domain and published under CC0. API access and downloaded datasets are separate options. Source: https://fdc.nal.usda.gov/api-guide/
- Kroger's developer reference, quick-start, and terms URLs returned no substantive readable content through the research browser. Commercial use, caching rights, actual limits, and access conditions remain unverified. This blocks committing to live integration, not a clearly labeled sample-data demo. Sources: https://developer.kroger.com/reference/ and https://developer.kroger.com/documentation/public/getting-started/quick-start and https://developer.kroger.com/terms
- Instacart's overview advertises shopping-list integrations with pricing and availability, but its API FAQ describes link-based product matching and warns quantities are not guaranteed to match. Do not infer an accessible raw price feed from the overview. Review exact endpoints and commercial access before choosing it. Sources: https://docs.instacart.com/developer_platform_api and https://docs.instacart.com/developer_platform_api/faq

## Folder access

The new local folder is attached to the existing Claude chat. Following renewed user approval, session access was granted through the native folder prompt on November 1, 2026. The persistent "Don't ask again" option was left unchecked. Earlier attachment rejections are resolved for this session.

Claude has been told to work only in this project folder and preserve this record.

## PM-001 review outcome

Claude delivered the checkpoint and corrected the initial unsupported founder assumptions, the $41 versus $41.10 example, incomplete meal coverage, and categorical competitor claims. Codex accepted the research for a labeled local demo. This is not confirmation of demand, commercial API permission, exact checkout accuracy, or profitability.

The closest products advertise overlapping capabilities. Their behavior has not been tested. Kroger's terms remain unread and unverified. USDA's public-domain statement was independently confirmed. Instacart's overview alone is insufficient to establish raw price access.

## BUILD-001 assignment sent

The folder is attached. Claude delivered the following slice and completed the targeted QA fixes; Codex accepted it as a local usability demo.

- Static HTML/CSS and ES-module JavaScript with a separate pure calculation engine; 6–8 sample recipes and a small bundled catalog.
- Household, budget, selected meal goal, pantry quantities, recipe selection, basket, swap/undo, and persistent shopping checklist.
- Clearly labeled fictional prices and unvalidated recipes. Show the user's selected meal coverage without implying nutritional adequacy.
- Aggregate shared ingredient requirements before pantry subtraction and rounding to whole packages. Validate quantities and money inputs.
- Value only newly purchased food in purchased-cost-used and purchased-value-left. Their sum must equal the purchase subtotal. Unknown pantry historical costs remain unknown.
- Missing prices prevent a within-budget confirmation. A known subtotal already above budget still establishes a minimum overrun.
- Omit protein totals and optimization until supported by identified nutrition data.
- Use meaningful Node built-in tests and a narrow mobile layout; supply local run instructions and actual test results.
- Stop after implementation for independent QA. Preserve this project record.

### Independent acceptance checks

1. Need 600 g from 454 g turkey packs at $4.99: buy 2, pay $9.98, retain 308 g.
2. Need 14 eggs, own 12, buy dozen at $2.49: buy 1 pack, retain 10 eggs.
3. Two recipes each use 200 g cheese; 454 g packs: buy 1 pack.
4. $42.82 basket versus $40.00 budget: $2.82 over, without dropping meals.
5. Unknown price: unknown budget status unless the known subtotal already exceeds the budget; never count the missing item as free.
6. Swap and undo: restore identical quantities, lines, and cents.
7. Coverage: count against the user's explicitly selected goal, with no claim that partial meals cover the week.
8. $4.29 purchase, 10/16 consumed: $2.68 purchased cost used, $1.61 purchased value left.
9. Reject negative/nonfinite quantities, invalid package sizes, and invalid currency precision; avoid silent truncation.

## Next review

Review the Walmart feasibility report, then test the sample app with shoppers before committing to a larger build. Keep the accepted demo working, with sample data labels. See QA.md for the completed prototype review.

## Walmart primary-source review

Codex read the following official public pages in Chrome, signed out, on November 1, 2026:

- [OPD introduction](https://www.walmart.io/docs/opd/stores-recipe/grocery-introduction): localized grocery pricing and availability are documented capabilities. Third parties must set up an Impact Radius affiliate account and request access; Walmart business managers evaluate fit for a private partnership network. Approval and a response are not guaranteed.
- [Realtime pricing and availability](https://www.walmart.io/docs/opd/stores-recipe/catalog-pricing-and-availability-realtime): an OAuth-protected API takes offer IDs and optional store/ZIP inputs and returns prices and availability. The documented limit is 20 offers and one store/ZIP per request. Omitting ZIP defaults to San Bruno; a future implementation must explicitly pin the shopper's intended store and location. We have not called the API or tested actual product coverage, reliability, or checkout accuracy.
- [Walmart I/O terms](https://walmart.io/termsandcondition): the public page is dated September 30, 2020, and limits API access to affiliate advertising unless Walmart gives express written permission. Its age and legacy program references mean current applicable OPD/partner conditions must be clarified; do not assume listed commission rates or daily call limits apply to OPD.

Decision: an official technical route exists, but live pricing is not ready to implement. No account was created, agreement accepted, credential used, or access request submitted. A manual dated-price experiment is optional for learning about usability; it does not fulfill the intended automated product by itself. Its typing time and repeat use must be measured, not assumed.

VALIDATE-001A accepted after correcting the original secondary-source claim and checking the official OPD documentation. See [WALMART-FEASIBILITY.md](WALMART-FEASIBILITY.md). Current milestone ends with the tested local prototype and a documented access path; no additional integration code was commissioned.

## BUILD-002 acceptance

Delivered and accepted after targeted QA fixes. Final suite: 78 tests pass. Independent planning oracle: 200 randomized comparisons pass. Browser review and server-off reload completed; see QA-002.md for exact coverage and limits. Runtime release: Pantry Plan.zip; hosting assets: dist/. Open START-HERE.md for launch instructions. No live pricing, hosting or physical-phone installation is claimed.

## Battery and design preferences — November 2, 2026

User reported battery drain and requested no leftover processes. Codex stopped preview server PID97003 and shut down both booted iPhone simulators; verified no booted devices, no app build/test processes and no listener on port5173. Do not restart background tests or simulators automatically. Start only what is needed for an explicitly selected trial, then shut it down after the trial. Claude has been told to hold implementation. User intends to make their own Figma screens later; no Figma file/screens exist yet. Await those designs before assigning UI replacement. Native build and command-level launch succeeded; native tests remain unresolved.

## Native trial opened — November 2, 2026

User selected native iPhone simulator. Only iOS27 iPhone17Pro C7B2AC18-6AD5-4E21-80A0-150DC08FAC52 was booted and existing PantryPlan launched (PID22211). Xcode27 uses Contents/Applications/DeviceHub.app for the display, per Apple docs; older Simulator.app path does not exist. Device Hub open took several minutes. CUA screenshot verified native Plan screen visible. No build, tests or web server started for trial. Keep this one simulator only while user tests; shut it down when user finishes.

## Transfer to Claude Code — November 2, 2026

User corrected the implementation surface: previous work used Claude desktop chat, and they explicitly requested transferring everything to Claude Code. Codex prepared CLAUDE.md and HANDOFF.md in this folder, created a local Claude Code environment named Pantry Plan pointing directly here (no worktree/cloud copy), and sent a handoff-only task in a new Code session. The old chat remains historical; Claude Code is now the requested implementation surface. Existing unrelated Code sessions were not modified. No build/test/server/simulator restart is part of the handoff. Await Code acknowledgment and user feedback/designs.

Transfer confirmed: new local Code session **Pantry Plan — Claude Code**, https://claude.ai/epitaxy/local_563bb866-0d42-4a2e-b359-da7f1265f413 . Claude Code read CLAUDE.md, HANDOFF.md and status records, verified the exact working folder and native/web files, acknowledged implementation ownership and battery/Figma constraints, and finished the handoff without launching builds/tests/runtimes or changing app code. Use this session for further implementation; the old chat is historical.

## Next milestone scoping — November 2, 2026

User wants real retailer connectivity, stronger screens, and AI meal/cart creation. Confirmed present implementation is deterministic selection from seven sample recipes plus exact basket math; no generative model or store integration exists. Claude Code owns NEXT-MILESTONE.md research/spec work. Codex is independently reviewing primary retailer documentation. This task is lightweight planning only: no builds, simulators, servers, API credentials, account applications or implementation yet. User Figma screens are still forthcoming.

Claude Code delivered NEXT-MILESTONE.md with primary-source store comparison, an unsent Walmart use-case/questions draft, AI validation architecture and a Figma frame/state brief. Codex review: first validate authorized real product/quote/cart access; proposed screen structure is a testable hypothesis, not a proven best layout. The existing 7-recipe optimizer is not generative AI and cannot scale unchanged to a large library. Preserve recipe-source permissions and truthful price status. No account application or runtime was started. Native simulator-free Package.swift/run-logic-tests.sh harness also exists now; its existence is not evidence tests ran. Continue only scoped next work; battery preference remains.

## BUILD-003 authorized — November 2, 2026

User approved proceeding. Claude Code assigned native-focused store quote/product contracts, strict AI draft validation and provider/gateway/client vertical slice, bounded fixture-based tests, and an unsent Walmart partner application draft. No live retailer credentials or model credentials supplied. User then asked about cloud for many users: coordinator steered hosted AI API as primary production direction, homeQwen optional for dev/evaluation. Keys stay server-side; local gateway must not become public without proper per-user auth and operational limits. No simulator, continuous tests or long-running preview/model server. Existing data and QA-002 invariants preserved. Figma replacement waits for user frames.

## BUILD-003 delivered for review — November 2, 2026

Claude Code delivered BUILD-003.md, shared store/meal-draft contracts, validated store readiness, hosted Anthropic and optional OpenAI-compatible provider adapters behind a local-only gateway, native AI client/review controls, and unsent WALMART-APPLICATION-DRAFT.md. Claude reports173Node tests and500basket checks passing. Codex read the delivery and independently confirmed the saved host logic log reports63executed/0failures; this is native logic on macOS, not simulator XCTest. All providers used fakes. No real AI/store credentials or calls, no actualcheckout, no publicgateway/auth deployment. BUILD-003 Xcodeproject rebuild/newUIvisualreview remain incomplete. Status: delivered, independent codeQA pending; do not claim live integration or production readiness.

## BUILD-003 independent QA — November 2, 2026

Supersedes the delivered-for-review counts above. Claude Code fixed stale drafts after exclusions/household/request-text edits and provider changes, exposed adapted ingredient quantities/servings for review, rejected ambiguous duplicate contexts, blocked provider redirects, bounded native response reading, and corrected the unsent Walmart pitch. Codex independently reran 176 Node tests and 75 host Swift tests (zero failures/skips, real local gateway with fake upstream only), confirmed web rejection of an unsupported adapted-plan backup, and built the final Xcode project successfully. Installed/launched the final native app and visually inspected initial Plan controls in Device Hub. Deeper interactive screen QA remains incomplete because CUA coordinate actions returned `noWindowsAvailable`; adaptation disclosure/Settings were not visually verified. See QA-003.md for evidence and limits.

Code checks accepted for this local milestone; no live AI/store or production release acceptance. Next external dependencies: Anthropic account/model/secure key configuration and spend limit for a bounded real-provider evaluation; Walmart partner approval/credentials for a real store quote/cart proof. Application remains unsent. Figma replacements wait for user's own frames. All QA servers/build/test processes stopped, no booted simulator or 5173/8787 listener, Device Hub quit. Leave Claude running; no further implementation/runtime work until a new scoped task.

## User-started live AI check prepared — November 2, 2026

User reports API key entered privately as an exported variable in their own Terminal and confirms a monthly Console limit of $5 or less. Neither agent accessed the key or that Terminal. Claude Code created `scripts/check-live-ai.js` and `LIVE-AI-CHECK.md`: user runs a single command from the same Terminal, making one fixed benign request through the existing gateway to `claude-haiku-5-5`, with no retries, a temporary loopback port, 55-second provider timeout and 60-second client deadline. Stops its gateway afterward; does not configure or modify the native app. Codex caught an unbounded cloned response reader; Claude removed optional token reporting and added an oversized-response regression. Codex independently verified the final 8 fake-only helper tests pass; Claude reports the full Node suite now passes184. No paid/live call has been made by either agent. Await user's sanitized command output to establish live connectivity. No simulator or app server was left running.

## Native AI trial prepared and Walmart signup opened — November 2, 2026

User reports the live check passed (full output was not supplied). User authorized the native trial and asked how to obtain store access; they have no Impact affiliate account. Claude Code prepared `scripts/try-native-ai.js` and `NATIVE-AI-TRIAL.md`. The user starts it from the Terminal holding the private exported key. It makes no automatic inference, caps at5requests/2perminute/1concurrent, auto-stops after15minutes, cancels upstream work on shutdown and binds only127.0.0.1:8787. Native Settings uses `http://localhost:8787` because Apple's current docs describe IP-address ATS restrictions from iOS17; runtime verification of localhost is still outstanding. No speculative transport-security exception added. Claude fixed keyboard Done for the AI field. Codex independently ran all10fake-only launcher tests successfully and built the final native project (BUILD SUCCEEDED, `ios/build/logs/native-ai-trial-build.log`). Claude reports194Node tests and75hostSwift tests with1skip/0fail prior to the keyboard-only fix; no new logic tests needed for that UI fix.

CUA then explicitly reported the Mac is locked and cannot be unlocked automatically. User was asked to unlock; do not try to bypass the lock. No simulator was booted or live gateway started in this turn. Native app trial remains to be connected and exercised, not accepted as working end to end. Neither agent accessed the key or made a paid inference.

Codex rechecked rendered official Walmart OPD docs, confirmed Impact account then private API access request, and opened the official affiliate Sign up flow at Walmart identity sign-in in IAB. No fields entered, account created, terms accepted or application submitted. Current form behind login remains unseen. WALMART-FEASIBILITY.md records current route and distinction between affiliate membership and separate OPD access. Continue signup privately with user; use WALMART-APPLICATION-DRAFT.md for reviewed pre-launch description after identity/form requirements are known.

User replied “Unlocked.” Codex checked status: no gateway running on8787 and no booted devices. Booted only the iOS27 iPhone17Pro, installed the final build and launched PantryPlan (PID32052). Device Hub still returned `noWindowsAvailable`, then explicitly reported the Mac locked again when raising/observing the window. No UI settings changed, no test-response server started and no paid inference made. Shut the simulator down again (verified no booted devices, no8787listener) to avoid idle battery drain; closed owned Device Hub. Native app end-to-end connection remains pending actual interactive access and the user-started private-key gateway.

User subsequently restarted the private-key gateway and said “got it.” Codex confirmed `GET http://localhost:8787/v1/status` reports configured Anthropic/claude-haiku-5-5 (status only, no inference/key access). Opened only the iOS27 iPhone17Pro, installed final app and launched PID34660. Computer control now works for deliberate150ms taps and typing. Visually inspected Settings, typed/saved `http://localhost:8787`, and saw the Saved message. `paste` pulled stale simulator clipboard content once; cleared it using Select All and `typeText`, then verified exact URL before saving. Never paste keys into this app. Settings now configured persistently, but the native request round trip is still unverified. Visually saw Store check Not connected, disabled Send to store, and missing retailer access explanation.

CUA scroll/drag gestures are unreliable in Device Hub; one gesture overshot to the bottom, status-bar clock tap returned to top, but cannot yet position AI input. Asked user to manually scroll until the AI field is visible. Leave the single simulator and user-started15minute gateway only for the active authorized trial; no other runtime/build/test started. Do not claim a live native AI request succeeded until its review result is observed.

## FRONTEND-001 implemented — November 2, 2026

User explicitly moved on to frontend and selected Create a new design now, superseding the earlier wait for Figma. Claude Code implemented the native redesign: off-white/white/green SF design system;4tabs Plan/Shop/Pantry/Saved; compact week overview with Edit Week sheet; dedicated AI composer/review; pinned shopping action; basket details separate; clearer checklist/progress; pantry search/grouping/inputs; saved/prices/settings matching surfaces. Backend/Core/AppModel/contracts/storage untouched (32file hash comparison confirmed). Web frontend unchanged. Codex sent back and Claude fixed incomplete-total wording, custom input boundaries, and an actual rendered metric-layout failure. Final Xcode build succeeded; host75tests1skip0fail.

Codex visually reviewed main default/light phone screens and key routing/checklist/unknown-price states, and verified a real native client/local gateway/validator round trip with an explicitly labeled fake response, including AI review and expanded comparison entry. This proves localhost works in the native app without an ATS exception; paid hosted inference in the native app remains unverified. No fixture was applied to the user plan, and temporary price/checklist changes were restored. See FRONTEND-001.md and QA-FRONTEND-001.md for scope, evidence and remaining dark/large-type/VoiceOver/device coverage. Frontend milestone accepted within inspected coverage, not production release. Fixture, simulator and Device Hub stopped afterward; no servers/build/test runners left active; preserve Claude/unrelated session.

User requested to see the frontend and find an anti-slop skill/plugin. Opened only iOS27 iPhone17Pro, launched existing final app PID38415 and brought compact Device Hub Plan screen forward; left this one simulator for the explicitly requested viewing. No AI server/build/test started. Stop it when user finishes. Used find-skills and plugin-management discovery. Verified Impeccable (`pbakaus/impeccable`) via current GitHub README and skills.sh canonical `impeccable` listing (~381Kinstalls/~100Kstars). Canonical skill replaces deprecated `frontend-design` folder. Provides critique/audit/polish and anti-pattern checks, supports Claude Code; registry skill also mentions native-platform guidance. Browser/JSX detector is not a substitute for native visual QA. Recommended as the closest match, not installed or executed. Plugin search found design tools (Product Design/Figma/MagicPath etc.), but none was installed/connected. Discovery does not authorize a fresh UI rewrite; wait for user direction before applying the new skill.


## November 3, 2026 — Summer Fruit Table native frontend

Owner selected summer on the fruit/grocery retry board (258bab39, code-led). Claude Code implemented native fruit vectors, peach regions, strawberry actions and continuous dinner lists across the frontend. Codex captured native iPhone17Pro/iOS27 light/dark/AX XXXL evidence, returned four material fixes, verified the corrected build and unchanged28protected files. Fresh independent full re-review disposition ship after a row evidence recapture. DESIGN.md plus .impeccable/design.json record actual system. Exact coverage and limits: QA-IDENTITY-003.md. Original demo user plan/settings restored; one simulator open for trial, no owned servers/builds/tests or paid calls. Real retailer access and live native AI remain separate incomplete integrations.


## November 4, 2026 — simulator-off instruction

Owner requested continuation without running the simulator. Previous trial simulator stopped (or confirmed off) without booting anything. No simulator is authorized to start for continuation. Native visual evidence and final ship review already exist; further checks use files and bounded host checks only. Current frontend implementation and design documentation are complete at the QA scope, with existing AI/store and device-testing limits retained.


## November 4, 2026 — Walmart access process initiated

Owner explicitly authorized starting access application. Verified official affiliate signup redirects to Walmart identity login; opened for owner sign-in. OPD introduction explicitly requires Impact account first and separately reviewed private partnership access. Request Access redirects to walmart.io/login while signed out. Application draft refreshed with current truthful pre-launch description. No application/terms/account submission or grocery API call made. Authentication and required applicant details pending. Simulator remains off.

## November 4, 2026 — direct Codex continuation and offline meal evaluation

Owner reports school network blocks Walmart and Claude, and explicitly authorized Codex to take over development ("looks like its just gonna be you"). The earlier coordinator-only role is superseded for this continuation. Do not bypass network restrictions. Claude task delivery failed with ERR_CONNECTION_RESET; do not claim Claude received or implemented MEAL-QA-004.

Codex implemented MEAL-QA-004 directly: 12 synthetic shopper contexts, an offline saved-response evaluator using existing JS validators/planner, sample responses, a human-review rubric and 15 focused tests. Final bounded full Node suite: 209 passed, 0 failed/skipped. Demo passes its automated checks while retaining 3 capability limitations and 12 required human reviews; real model quality remains not evaluated. No app/native UI, user data, source pricing or AI request contract changed. No paid API call or simulator startup. See MEAL-QA-004-DELIVERY.md and evaluation/README.md.

Confirmed product gap: saved pantry quantities are applied in basket arithmetic but not supplied in the model's structured context. Timing and recipe preparation also lack verified data. Next proposed implementation is pantry-aware AI context and invalidation on pantry edits, not more visual redesign. Walmart signup/access remains deferred until an allowed connection is available.

## November 4, 2026 — BUILD-005 pantry requests and actual Orders

Owner authorized implementing pantry-aware AI and requested old/last orders; structured clarification was **only actual store orders**. Codex implemented directly. AI now receives validated pantry quantities/units on explicit request, with before-send disclosure and stale cancellation on changed/invalid pantry. Output contract stays v1; optional request extension accepts legacy omission and explicit empty pantry distinctly. Price and package math stay deterministic, and no model price/order data is sent.

Orders now has Shop/Saved entry points, explicit unconnected shipping state and a verified external Walmart Purchase History link. Future retailer provider list/latest/detail states exist and are fixture-tested; no real order API/auth/provider is configured. Real-history access remains unresolved, separately added to the UNSENT Walmart draft. No checklist archival or storage schema change ships; orders stay out of backups and AI payloads.

214 Node tests passed. Host Swift: 86 executed, 1 skipped/0 failures, then the skipped native-client/gateway test passed separately with nonempty pantry and fake upstream. Generic iOS build succeeded with two jobs. Simulator remains off, with no new UI captures. Fresh generic Impeccable source reviewer found no material source blocker, but disposition recapture is deferred under the user's simulator prohibition; rendered extension approval remains open. Ordinary-extension documenter preserved both design authority files. See BUILD-005.md, ORDER-HISTORY-ACCESS.md and linked reviews for exact evidence and limits. No live/paid request or store-account submission.

## November 4, 2026 — grocery flow research and incorporation proposal

Owner requested substantial research into Walmart, Instacart and comparable grocery flows to incorporate into Pantry Plan. Codex reviewed official consumer/help/product/developer sources across Walmart, Instacart, Kroger, Target, Mealime and AnyList, including current AI-shopping announcements and the distinction between Instacart Developer Platform and retailer-only Connect. Research and evidence limits are in research/GROCERY-FLOWS-2026-11-04.md; implementation-ready screen/workflow proposal is FLOW-006.md.

Recommendation: preserve the fruit identity and four tabs; improve plan-first setup, meal/ingredient understanding and a department-grouped shareable shopping list before more gated retailer scope. Exact store/product review precedes any store-specific budget confidence. Real orders stay separate from plans and checklist history; checkout handoff is not confirmation. AI meal/cart creation already exists in documented competitor products, so proposed value should be tested around understandable pantry/package dinner budgeting. Prior broad link-only Instacart wording is qualified by current introduction vs concrete endpoint evidence; no raw-price/history entitlement is inferred.

This is a researched proposal, not implemented screen changes, new access approval or measured usability results. No account, purchase, paid inference, deployment, development server or simulator was started. Current BUILD-005 source and its visual-review limits remain in force.

## November 18, 2026 — simpler week and Walmart cart button (Claude Code)

Noah found the iPhone pilot "way too much." Claude and Codex rethought it in chat; the owner chose a one-text, one-reply test (research/SATURDAY-TEXT-TEST.md) and asked for the app to send groceries straight to the Walmart app.

Walmart: `https://www.walmart.com/affil/cart/addToCart?items=ID%7CQTY,...` tapped in Messages on Noah's iPhone opened the signed-in Walmart app and added all 8 test groceries on top of the existing cart; typed into a signed-out browser it filled a guest cart. `affil.walmart.com` has no Apple app-site-association, so only the www host opens the app. Test groceries were partly removed by Claude; the owner is removing the rest.

App (native, Claude implemented): SundayShopView has **Send to Walmart cart**, which opens that link with `.universalLinksOnly`, asks before sending again, and falls back to a browser only on request. Item matches for all 21 pilot groceries live in `WalmartCart` (SundayWeek.swift), matched by hand on walmart.com Nov 18 with no prices stored; quantities round the week's remaining need up to whole Walmart packages. The weekly tab is now **This week**: every dinner is included (no Keep step), each card offers its cheapest swap with the sample-price change, a "tell me what to change" row opens the existing request/setup sheet, and **Get groceries** is the one main button. Favorites and the full swap list moved to a long-press menu. Groceries opens on the Walmart route. Figma: page "Simplified flow · Nov 18" in the iPhone Screens file (source research/simplified-flow-screens.py).

Checks: iOS type check of all sources passed; host logic tests 158 run, 1 existing skip, 0 failures, including 3 new Walmart-link tests. Not seen on a device or simulator; the button has not been tapped from the app. Nothing committed.

### November 18, 2026 (later) — review fixes and "Change this dinner" (Claude Code)

A three-lens code review with a skeptic pass confirmed six issues; all are fixed. The setup sheet now always opens on the page the button names. Walmart sends are tracked per week (`WalmartSendLog`), so a swap after sending can't hide an earlier send; re-sending asks first and offers "Send only what's new". The pilot catalog's package sizes now equal the Walmart matches (chicken 3 lb, black beans 15 oz with 212 g half-can portions, Cajun 8 oz, oil 48 fl oz; marinara match is the 24 oz jar), and a test checks every menu at 1, 2, 4 and 8 people so the list and the cart always agree. The Send button uses the primary style (dark-mode contrast), and VoiceOver labels and sample-price wording were corrected.

For beginners and older adults, the price-picked one-tap swap and the long-press menu were replaced by a visible **Change this dinner** button on each dinner. It opens a plain list of the other dinners: favorites first, each with what it uses and a small "about $X less at sample prices" note, one tap to choose (Undo stays). Making a dinner a favorite moved into that list. The dinner name row now says "Steps" so it doesn't look like the change control. Proposed five-minute test: change a disliked dinner to one the person chooses within 60 seconds, then reach Groceries; pass at 4 of 5.

Checks: iOS type check passed; host logic tests 160 run, 1 existing skip, 0 failures. A second regression review was interrupted when the session restarted and did not finish. Not seen on a device. Nothing committed.

## November 18, 2026 (evening) — full native redesign: Plan, Shop, Cook (Claude Code)

Owner asked for a from-scratch redesign after the previous one looked almost identical on the phone. Three organizations were explored (one long timeline; swipeable dinner cards with a grocery drawer; three modes for planning, the aisle and the counter); the three-mode one was built.

- **Shell** (Views/KitchenShell.swift): a custom bottom mode bar (Plan, Shop, Cook) replaces the single navigation stack. Library sheet holds the saved-week planner (saved plans, pantry, prices, backups, AI review) and Haiku pairing.
- **Plan** (Views/SundayPilotView.swift → PlanScreen): heavy rounded headline, Generate 5 dinners as the first full-width action, a dark sample-cost block with budget meter, color-blocked numbered dinner tiles (favorite, Swap, Cook), undo bar for Generate and Swap, swap sheet with favorites first and sample-price deltas.
- **Shop** (Views/SundayShopView.swift → ShopScreen): big progress count, sample and actual totals in separate boxes, Walmart send with the per-week duplicate safeguards unchanged, rows grouped by store aisle with 68 pt targets, checked items drop to "In the cart". Store tools moved to a Pickup and prices sheet.
- **Cook** (Views/SundayCookingView.swift → CookScreen): dinner strip, one step at a time on an always-dark panel with 60 pt Back/Next, tap-to-gather ingredients, "mark cooked", screen kept awake.
- **Household** (Views/SundaySetupView.swift): one page for people, dinners, budget, shopping day, tastes, Haiku request, food at home and dinners to skip.
- **Identity** (Views/Theme.swift, Views/KitchenStyle.swift): Paper and Persimmon palette (no green), expanded small caps, rounded black numerals, per-dinner color blocks. Model change: optional `cooked` set on SundayWeek (old saves still decode).

Checks: Debug simulator build succeeded (iPhone 17e, iOS 26.4); host logic tests 160 run, 1 existing skip, 0 failures. Light, dark and accessibility-extra-large captures plus flow captures are in captures/redesign-v2 (compare.png is the same-size before/after with a blurred row). Flows ran through DEBUG-only launch hooks that call the same actions as the buttons; there is no Simulator GUI or native simulator integration on this Mac, so real finger taps were not exercised. The real Walmart path was exercised on the simulator, where no Walmart app exists, so nothing reached a retailer; duplicate-send was exercised with the DEBUG fake-send flag. The legacy saved-week planner was not rebuilt, only re-themed. Not on a device; nothing committed.

## November 19, 2026 — Ink and Saffron palette (Claude Code)

Owner liked the Plan / Shop / Cook redesign but found the colors odd, asked for palette research with a side-by-side preview, then approved applying the recommendation. The study compared the shipped Paper and Persimmon colors with Market Blue, Ink and Saffron and Aubergine on identical Plan, Shop and Cook mocks in light, dark, Increase Contrast, simulated protan/deutan/tritan vision (Machado 2009) and a modelled glare view. Measured problems in the shipped colors: the persimmon action was nearly the error red (CIE76 color difference 12.6, 6.9 for deuteranopia), and with Increase Contrast the selected mode in dark mode (2.1:1) and the shopping meter (2.1:1 light, 1.8:1 dark) fell below WCAG 1.4.11's 3:1. Study images, metrics and script: captures/palette-ink-saffron/study/.

Applied (colors only; no layout, model, storage or behavior change): actions and selected states are ink (near-white with dark labels in dark mode) through a new `onAction` token; saffron is a highlight on the cost card and the cooking step card, which is now pale saffron with ink text in light mode; meters use their own `progress`/`progressTrack` tokens so Increase Contrast no longer weakens them; switches use `toggleOn`; the undo bar is an ink capsule; dinner tones were re-tuned; AccentColor asset updated. Files: Views/Theme.swift, Views/KitchenStyle.swift, Views/SundayCookingView.swift, Views/SundayPilotView.swift, Views/SundayShopView.swift, Views/KitchenShell.swift, Views/AIDraftViews.swift, Views/PlanView.swift, Views/SundaySetupView.swift, Assets.xcassets/AccentColor. DESIGN.md and .impeccable/design.json updated.

Checks: iOS type check passed; host logic tests 160 run, 1 existing skip, 0 failures; Debug simulator build succeeded and light (all sheets), dark and Increase Contrast light/dark captures are in captures/palette-ink-saffron/. Every measured pair passes in all four modes. The iPhone 17e simulator was shut down afterwards; two other booted simulators (Pantry Plan Trial, iPhone 17 Pro) were left alone. Not yet installed on Noah's iPhone. The published Paper and Persimmon design-system artifact still shows the old colors.

### November 19, 2026 (later) — rolling numbers and undo bar polish (Claude Code)

From a UI-libraries video the owner shared (web libraries, not usable in SwiftUI), two ideas were applied natively. Rolling numbers: Plan's estimated cost and Shop's "N of M in your cart" use `.contentTransition(.numericText)` with a short snappy animation, instant with Reduce Motion. Undo bar: hides after 8 seconds untouched, pauses while touched, swipes down to dismiss, has a VoiceOver "Dismiss" action, announces the change with "Undo is at the bottom of the screen", announces a restore, and never auto-hides while VoiceOver is on. Files: Views/SundayPilotView.swift, Views/SundayShopView.swift. Checks: iOS type check passed; logic tests 160 run, 1 skip, 0 failures; simulator swap flow showed the bar at 3 s and gone at 11 s, and undo restored the menu (captures/palette-ink-saffron/motion/). The number animation itself and touch/swipe were not exercised (debug hooks only); not installed on Noah's iPhone.

### November 19, 2026 (evening) — weekly rhythm from the engagement research (Claude Code)

Owner asked for research on design thinkers and on keeping users coming back (research/ENGAGEMENT-RESEARCH-2026-11-19.md), then approved all nine recommendations. Pantry Plan's natural frequency is weekly, so nothing is daily, there are no streaks, badges or savings claims, and a skipped week costs nothing.

Built: (1) a ready next week — when every dinner is cooked or the week is six days old, Plan shows how the week went and next week already planned from the same household, favorites and skipped dinners ("Start next week"); food at home starts empty and last week's leftovers are an optional "Leftovers from last week?" shortcut; a "Your week is ready" banner with "Looks good" follows. Household's "Plan next week" now uses the same path. (2) One optional reminder, the evening before shopping day at 6 PM, off by default, behind the iOS permission prompt; only the next one is ever pending and it is rescheduled only when the app opens, so an ignored reminder is never followed by another. (3) A week-ending card on Plan and "That's every dinner this week" in Cook. (4) "N of M cooked this week" with a meter in Cook; a weeks-planned count that only goes up. (5) "Planned around your N favorites, skipping N dinners you don't want" under the Plan title. (6) "Skip a week" (wrap card and Household): seven days with no shopping prompt or reminder. (7) "Share this week" on Plan (dinners plus packages as text). (8) A once-only new-year / new-school-year card in the first two weeks of January and September. (9) "Everything's in your cart. Next: cook." in Shop and clearer Walmart send wording.

Storage: `SundayWeek.startedAt` (optional; older weeks get today's date on first open) and a separate `kitchen.rhythm.v1` record plus `kitchen.weeklyReminder.v1`. No change to menu math, prices, the shopping record or the Walmart send log. Files: Core/WeekRhythm.swift (new), Core/SundayWeek.swift, Views/WeekRhythmViews.swift (new), Views/KitchenShell.swift, Views/SundayPilotView.swift, Views/SundaySetupView.swift, Views/SundayCookingView.swift, Views/SundayShopView.swift, PantryPlanTests/WeekRhythmTests.swift (new, 7 tests).

Checks: iOS type check passed; host logic tests 167 run, 1 existing skip, 0 failures; Debug simulator build succeeded and captures of the wrap card, ready banner, skipping banner, fresh-start card, Shop complete state, Cook progress and the reminder toggle are in captures/week-rhythm/. Not seen: the Cook week-done card (below the fold), an actual delivered notification, and anything by touch. The iPhone 17e simulator was shut down; the two other sessions' simulators were left alone. Not on Noah's iPhone, nothing committed.

### November 19, 2026 (night) — growth brainstorm, everything buildable (Claude Code)

Owner asked to do every brainstorm item. Plan and ownership: research/GROWTH-ROADMAP-2026-11-19.md. Launch preparation (real-price routes via Kroger, Instacart and the Walmart affiliate program; TestFlight tester guide and questions; App Store keywords and description; partner one-pager and email; business model; content rules): research/LAUNCH-KIT-2026-11-19.md. Nothing was signed up for, applied to, posted or sent.

Built in the app: **Your dinners** (Household): a household adds up to 8 of its own dinners from the pilot groceries, measured as a share of a store package, with servings and optional steps; they are planned, priced with the same example prices, swapped, shopped and cooked like the samples; a dinner in this week can't be deleted. Planning allows 7 dinners once 7 exist (invariant 1–7). **Less waste**: Shop names short-lived leftovers ("6 flour tortillas, about ½ of the 16 oz jar of salsa"); Swap marks "Uses up the leftover …"; the planner uses short-lived leftovers only as a final tie-break after cost. **Siri / Shortcuts**: "What's for dinner in Pantry Plan" answers from this week on the phone. **Receipt prices**: Pickup and prices can read a receipt photo on the phone (Vision, nothing uploaded, photo not kept); the shopper confirms each suggested price; prices are remembered with dates and offered next time ("Fill in prices you recorded before"); a rise since the last recorded price is shown. These stay labeled as the household's own and are never mixed into the example estimate. **Your weeks**: weeks planned and weeks shopped from the list, on the phone only, in Saved weeks and help.

Storage added (all on the phone, not yet in backups): `kitchen.householdDinners.v1`, `kitchen.priceMemory.v1`, `shoppedWeeks` in `kitchen.rhythm.v1`. Files: Core/HouseholdDinners.swift, Core/LessWaste.swift, Core/PriceMemory.swift (new); Core/SundayPilot.swift, Core/WeekRhythm.swift; Views/HouseholdDinnerViews.swift, Views/ReceiptViews.swift, Views/TonightIntent.swift (new); Views/SundaySetupView.swift, Views/SundayPilotView.swift, Views/SundayShopView.swift, Views/KitchenShell.swift, Views/KitchenStyle.swift, Views/WeekRhythmViews.swift, App/PantryPlanApp.swift; tests HouseholdDinnerTests, LessWasteTests, PriceMemoryTests (10 new).

Checks: iOS type check passed; host logic tests 177 run, 1 existing skip, 0 failures; planning 14 dinners into 7 slots takes about 0.4 s on the Mac host (the end-of-week card now plans its preview once); Debug simulator build succeeded and captures are in captures/growth/. Not tried: a real receipt photo, Siri by voice, the dinner editor by touch. Widget, Live Activity, Watch app and a shared two-phone list are waiting on Noah's approval because they change the Apple developer account (App Group, iCloud, new bundle IDs). Simulator shut down; not on Noah's iPhone; nothing committed.

### November 19, 2026 (late) — widget, Lock Screen count, Watch checklist, shared household list (Claude Code)

Owner approved the Apple developer account changes. Added two targets to the Xcode project (backup of the previous project file kept in the session scratchpad): **PantryPlanWidgets** (widget extension, bundle `local.pantryplan.PantryPlan.Widgets`) and **PantryPlanWatch** (watchOS 10 app, `local.pantryplan.PantryPlan.watchkitapp`, embedded in the iPhone app), plus a `Shared/` folder compiled by all three (a plain week summary, `PantrySnapshot`, and the Live Activity attributes). The signed device build registered and applied App Group `group.local.pantryplan.PantryPlan` (app and widget) and iCloud container `iCloud.local.pantryplan.PantryPlan` with CloudKit (app); codesign shows these entitlements.

What each does: the **widget** (small, medium, Lock Screen rectangular and inline) shows tonight's dinner, cooked count and, in medium, the cart count and next item; taps open Cook or Shop through `pantryplan://`. The **Live Activity** shows "N of M in your cart" and the next item on the Lock Screen and Dynamic Island; the shopper starts and stops it in Shop, and it ends 15 minutes after everything is in the cart. The **Watch app** shows tonight's dinner and the checklist; ticks go to the phone, which owns the list, and only land on the same list (list key). The **shared household list** shares only grocery names and package counts through the household's own iCloud (zone-wide CKShare, Apple's sharing sheet); invited phones see and tick the list; ticks merge item by item so two people ticking at once don't undo each other (HouseholdListMerge, tested); the sharer's phone checks for others' ticks every 20 s while open. No prices, budget or pantry are shared. The summary for widget and Watch holds dinner and grocery names only.

Files: Shared/PantryShared.swift, Shared/ShoppingActivityAttributes.swift, PantryPlanWidgets/PantryPlanWidgets.swift, PantryPlanWatch/PantryPlanWatchApp.swift, PantryPlan/Views/DeviceBridge.swift, PantryPlan/Views/HouseholdListSync.swift, PantryPlan/Core/HouseholdListMerge.swift (new); App/PantryPlanApp.swift, Views/KitchenShell.swift, Views/SundayShopView.swift; PantryPlan-Info.plist (Live Activities, CloudKit sharing, `pantryplan` URL scheme); PantryPlan.entitlements, PantryPlanWidgets.entitlements, PantryPlanWidgets-Info.plist (new); project.pbxproj.

Checks: simulator build (app with embedded widget and Watch app) and signed generic-iOS device build both succeeded; host logic tests 180 run, 1 skip, 0 failures; the app launched in the iPhone simulator, and the Watch app ran on an Apple Watch Series 11 simulator with sample data (captures/extensions/). Not verified: the widget on a Home Screen, a running Live Activity, Watch–phone sync on real devices, and any iCloud sharing (needs two iPhones on different iCloud accounts; the app group only works in signed builds). Before TestFlight, Noah deploys the CloudKit schema (record type `PantryList`) to Production in the CloudKit Console. All simulators used were shut down; other sessions' simulators left alone. Not on Noah's iPhone; nothing committed.

### November 19, 2026 (night, last) — 25 dinners and an information-design pass (Claude Code)

Owner: "we have all of the same exact meals we need a wider range", plus more design research on showing information most easily. Research and decisions: research/INFORMATION-DESIGN-2026-11-19.md (scanning and numerals, about four chunks, progressive disclosure, glanceability, per-step ingredients, structured choice).

**Menu range:** the pilot catalog grew from 6 to 25 dinners (chicken 8, beef 4, turkey 4, smoked sausage 3, beans and eggs 6) using 26 groceries. Five were added and matched to Walmart items by ID and listing size: ground beef 1 lb roll 15136791, russet potatoes 5 lb 10447837, Great Value spaghetti 16 oz 10534115, diced tomatoes 14.5 oz 10450990, frozen broccoli 12 oz 735585383. Example prices are invented. Every dinner has plain steps with USDA temperatures (Views/DinnerSteps.swift), an aisle, a receipt keyword and a dinner tone by main-ingredient family. A Beef taste was added; "Cheesy dinners" now covers four dinners. The Mac gateway's Haiku dinner list (gateway/foodPreferences.js) now lists all 25.

**Planner:** each combination is now scored exactly with the basket's arithmetic (FastScorer: pantry once, shared count fractions before rounding, whole packages), and only the winner is priced in full. A randomized test matches it to computeBasket on 240 menus, and the tight-budget global-minimum test still passes. Above 60,000 combinations it searches a pool (requests, favorites, non-recent, tastes, cheapest standalone). New rank within budget: requests, favorites, **not recent** (next week rotates away from this week's dinners; "Pick 5 different dinners" away from the ones on screen), taste variety, **at most two of one protein or style**, familiar starter, packages, cost, short-lived waste. Over budget: cheapest searched menu. `SundayWeek.recentRecipes` (optional) added.

**Screens:** Plan puts a compact cost card before the dinners, makes **Shop for N items** the one filled button, and moves "Pick 5 different dinners" and Share to chips; tiles are shorter. Swap groups about 20 choices under headings. Shop lists leftovers one per line. Cook shows "Uses: …" amounts under each step. DESIGN.md Plan and Swap entries updated; CLAUDE.md and PRODUCT.md invariants now say 25 pilot dinners.

Tests updated where they pinned the six-dinner results (the fixed starter basket math is unchanged and still asserted). Checks: host logic tests 184 run, 1 skip, 0 failures; Node tests 225 passed; iOS type check passed; simulator build passed and captures are in captures/range/ (Plan, grouped Swap, different dinners, next week ready, Shop, Cook step). Planning 25 dinners takes about 0.6–0.9 s in the unoptimized host test build; not timed on a device. Simulator shut down. Not on Noah's iPhone; nothing committed.

### November 19, 2026 (night, final) — no grams, and five more improvements (Claude Code)

Owner: "Get rid of grams. And find more things to do."

**No grams anywhere a person reads or types.** `qtyText` (Core/ShoppingPresentation.swift) now speaks US kitchen units: cups for rice, cheese, salsa, marinara, corn and frozen vegetables; tbsp/tsp for seasonings, oil and soy sauce; oz up to a pound, then lb in quarters for meat, pasta, potatoes and other weights; cans for black beans; fl oz for whole bottles. Tiny amounts say "under ¼ oz". Quantities are still stored in grams and milliliters (no storage or math change). The kitchen's Food at home now picks a share of the store package ("½ of the 2 lb bag · 2½ cups") for weight and volume items. The older planner's pantry takes ounces and fluid ounces, and its price editors offer oz and lb only (default oz, saved sizes shown in oz). Three older-planner tests now expect kitchen wording.

**Five improvements found and built:** (1) **Other things to buy** in Shop (milk, bread…): checkable, removable, in the shared text, listed for adding by hand on the Walmart route, never in the estimate; unbought items carry over to next week (`SundayWeek.extras`, optional). (2) **Cook step timers**: a step that names minutes ("Simmer 15 minutes", "12 to 15 minutes" uses the longer end) offers a one-tap timer with a countdown, a haptic and a local notification when done (asks for notification permission the first time). (3) **Not again** after cooking: adds the dinner to Never suggest and removes it from favorites; undoable. (4) **Next up** on Plan marks the first dinner not yet cooked. (5) **Kitchen backup**: Saved weeks and help can save this week, household dinners, recorded prices and weekly counts to a JSON file and restore one; a restore is fully checked (format, version, household dinners valid, the week opens with them, prices sane) and confirmed before anything is replaced (Core/KitchenBackup.swift). Canned goods in Cook now read "1 can kidney beans".

Tests: KitchenUnitsTests (2), KitchenBackupTests (3). Checks: host logic tests 189 run, 1 skip, 0 failures; iOS type check passed; simulator build passed; captures in captures/more/ (Cook in kitchen units with a running timer, the timer offer, Next up, Shop extras, Food at home pickers, Saved weeks and help). Not verified: a timer notification firing, a backup restored through the Files picker, the older planner's ounce fields by touch. Simulator shut down. Not on Noah's iPhone; nothing committed.

### November 19, 2026 (night, after) — easier to start: three steps, plain choices, dinner pictures (Claude Code)

Owner: "Don't really know where to start when using it", then, mid-task, choosing people and dinners "feels really complicated", "the dinners orientation feels really off", and "do some research if we need pictures". Research and decisions are in the second section of research/INFORMATION-DESIGN-2026-11-19.md.

Built: (1) **Your week in 3 steps** card on Plan (Plan · Shop · Cook, matching the mode bar). It shows done, current and to-do with counts, one sentence of what to do, and one button: "These look good · shop for N items", then "Go shopping", then "Cook <next dinner>". The step comes from `SundayWeek.currentStep(shopped:)` with new optional `dinnersConfirmed`; "shopped" means all items in the cart, a Walmart send, or nothing to buy, and starting to cook counts too. Shop shows "Step 2 of 3 · Shop", Cook "Step 3 of 3 · N of M cooked". (2) **No intro cards at launch** (still under Help and more). (3) **Plain names**: "Help and more" (was Saved weeks), "Household" (was Who's eating; the sheet is "Your household"), and the older planner and Mac pairing under **Advanced**. (4) **Headline sentence**: "5 dinners ⌄ for 2 people ⌄" are menus. People keeps the dinners and rescales; more dinners keeps these and adds new ones; fewer keeps the first ones. Undoable. (5) **Household sheet**: "How many people are eating?" and "How many dinners this week?" as every-answer buttons, then budget, Food you like and Food at home; the rest folds under More options. (6) **Dinner rows** lead with a dish picture (Apple emoji on the dinner color, never a photo), "Dinner N · Next up", name, uses and a labeled Swap button; the next dinner is outlined. Swap rows use the same pictures. Plan's order is now headline, steps card, dinners, cost card, Shop. The ready-week banner is folded into step 1 (its leftovers shortcut moved there).

Not done: real food photos. Stock photos would conflict with "no invented recipe photography" and MyPlate photos are non-commercial only; photographing the 25 dinners ourselves is the honest option and needs the owner's decision.

Checks: host logic tests 190 run, 1 skip, 0 failures (new WeekStepTests); iOS type check and simulator build passed; captures in captures/easier/ (first open light and dark, household sheet, Swap with pictures, Shop step 2, Cook step 3, Plan at step 3, accessibility extra-large text). Menus and buttons were not tried by touch. Simulator shut down. Not on Noah's iPhone; nothing committed.

### November 19, 2026 (night, photos) — real dinner photos, planned and supported (Claude Code)

Owner chose "Plan real photos". Rule kept: photos must be of our recipes cooked as written (no stock or AI images). Plan: research/PHOTO-PLAN-2026-11-19.md (all 25 dinner ids in five shared-grocery cooking weeks, a one-minute photo guide, rights). App: Views/DinnerPhotos.swift. A dinner shows, in order, the household's own photo (taken in Cook after marking it cooked, via camera or Photos; saved on the phone only at 1200 px, file-protected; "Your photo"), then a built-in photo (`dinner-<id>` in the asset catalog; "Our photo of this recipe, cooked as written"), then its drawing. Photos replace the drawing in Plan rows and Swap, and show as a wide header in Cook. NSCameraUsageDescription added; the camera is used only when the shopper taps Take a photo. scripts/add-dinner-photos.sh validates file names against the dinner ids, converts and scales photos into the asset catalog, and lists dinners still missing one (tested with a placeholder, then removed). Household photos are not in the kitchen backup file (size).

Checks: iOS type check and simulator build passed; a placeholder test image placed as a household photo showed in Plan and Cook (captures/photos/), then was deleted. The camera and Photos picker were not exercised. No real photos exist yet. Simulator shut down; not on Noah's iPhone; nothing committed.

### November 19, 2026 (late night) — a wider pantry, 43 dinners, and an AI dinner finder (Claude Code)

Owner: "need way more options for food, or we could just have the AI find the food and then make all the things for the cart", then "Yes, both".

**Groceries:** 20 added (46 total), each matched to a walmart.com item ID and listing size found by search on Nov 19: bacon 10293911, frozen chicken thighs 51259017, frozen tilapia 51259015, frozen meatballs 14336389, tuna 11965048, garlic 44391100 (counted in cloves, 10 per bulb), butter 132893363, sour cream 12335111, mozzarella 10452371, parmesan 10315402, chicken broth 44391066, elbows 10534107, BBQ sauce 593927194, teriyaki 16940527, refried beans 10534037, cream of chicken 10315223, hamburger buns 10450104, sweet potatoes 132720824, frozen mixed vegetables 817042496, frozen green beans 576704015. Skipped for want of a confirmed regular Great Value listing: carrots, lettuce, egg noodles, Italian seasoning. Example prices are invented. Each has an aisle, receipt words, a kitchen measure and, where short-lived, a leftover note. New tastes: Fish; Chicken and Pasta tastes cover thighs and elbows.

**Dinners:** 18 added (43 total), with steps and USDA temperatures (fish 145°F; reheated precooked meatballs 165°F), pictures, colors, styles (casserole, sandwich) and swap groups (Fish, Meatballs, Bacon).

**Planner speed:** scoring is now allocation-free (bitmasks and integer counters; only groceries a pool uses are scored) and the search limit is 40,000 combinations, so a week plans in about 0.25 s in the unoptimized host test build even with 43 dinners and 20 household dinners. Four tests that pinned exact dinners now check the rule instead (a pasta taste picks pasta; rotation; budget fit).

**AI dinner finder:** gateway route `/v1/dinner-ideas` (gateway/dinnerIdeas.js; the pairing companion forwards it with the same token, limits and 12-request session cap). Haiku receives the shopper's words and the 46 grocery names and package sizes, never prices, and returns up to three dinners as grocery IDs with amounts in quarter packages, servings and steps. The gateway rejects unknown groceries, amounts outside the allowed set, extra fields, price/calorie/health/allergen wording and unmatched phrases not in the request. The iPhone checks again (DinnerIdeas.parse → HouseholdDinner.validated). Plan → **Find a dinner with AI** shows each suggestion "Suggested by AI · check the steps before cooking" with the app's own estimate for the household; **Add to this week** saves it to Your dinners (`suggestedByAI`) and appends it, **Save for later** keeps it. With no connection it says "AI not connected" (no canned ideas; a DEBUG-only capture flag uses a fixed sample through the same checks). Household dinners limit raised to 20.

Checks: Node tests 228 passed (3 new for dinner ideas; food matching now lists 43 dinners); host logic tests 192 run, 1 skip, 0 failures (DinnerIdeasTests new); iOS type check and simulator build passed; captures in captures/ai-dinners/. Not verified: a live Haiku request (needs the Mac companion and a key; each tap is one paid request), any of the new Walmart items in a real cart. Simulator shut down. Not on Noah's iPhone; nothing committed.

### November 19, 2026 (late night, after) — choose your own dinners (Claude Code)

Owner: "I also want people to be able to choose what meals they want." Added **Choose dinners** (Views/ChooseDinnersView.swift), opened from step 1 of the 3-step card ("Choose my own dinners"; the instruction now says "Swap any you don't want, or choose your own") and from "Choose dinners yourself" under the dinners. It lists every dinner (43 plus the household's own) with search by dinner or grocery name, filters (All, Favorites, Your dinners, Chicken, Beef, Turkey, Fish, Sausage and bacon, No meat), and headed groups: Chosen (in pick order), Your favorites, Your dinners, then by main ingredient. One tap adds or removes, up to 7. Dinners on Never suggest are still choosable and say so. A bottom bar shows the cost of exactly the chosen dinners for this household against the budget (example prices) and **Use these N dinners**. Applying goes through `SundayWeek.choose(_:)` (1–7, distinct, known dinners; keeps cooked marks still in the week; marks step 1 done) and shows the undo bar.

Checks: host logic tests 194 run, 1 skip, 0 failures (ChooseDinnersTests new); iOS type check and simulator build passed; captures in captures/choose/ (Plan step 1, Choose dinners light and dark). Not tried by touch. Simulator shut down. Not on Noah's iPhone; nothing committed.

## November 25, 2026 — native household sprint

The iPhone app now opens with a suggested week, on-device dinner discovery, and **Add your own**. Dinner and week previews show the deterministic whole-package effect at example prices. The catalog contains 67 sample dinners. Households can attach a recipe reference photo, review previous plans, confirm packages that came home and see options for changing dinner with the groceries available. See [the sprint log](SPRINT-LOG.md), [the before-and-after simulator captures](captures/sprint-2026-11-25/README.md), and [the pilot guide](research/HOUSEHOLD-SPRINT-PILOT.md).

## November 26, 2026 — logo and app icon

The owner chose concept B from three logo directions: a fork set beside a plate makes the P. The polished mark, custom lettering and app icon are in [brand/](brand/README.md) as editable SVGs, with opaque 1024 × 1024 sRGB PNGs for light and dark. The iPhone app icon set uses those PNGs (light, plus a dark appearance). The Watch app now has its own icon set with the light PNG, named in its Debug and Release configurations (`ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon`). `scripts/make-icons.js` now draws the website icons and favicon from the same geometry, and the service worker cache moved to `pantry-plan-v1.0.5` so installed copies fetch them.

Checks: Xcode-beta's `actool` compiled both asset catalogs with no warnings; the Watch target alone built for the watchOS SDK with the icon in its `Assets.car`; the generated web icons match Chrome renders of the brand SVG (mean difference under 0.3 of 255); 228 Node tests passed. The full iPhone app was not built, and nothing ran on a simulator or device. Nothing committed.
