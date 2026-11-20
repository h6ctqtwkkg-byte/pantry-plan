# Build 005 ordinary-extension documentation check

Date: 2026-11-04.

Substitution: a fresh generic agent performed the shipped Impeccable documenter role using `reference/document.md` and `reference/degraded/documenter.md`; the harness did not expose the named documenter selector.

Scope: source-grounded comparison of the pantry-aware AI request and actual store-order extension against the incumbent Summer Fruit Table system. This is a documentation check, not a rendered finish verdict or a functional test result. No simulator, build, server, network request or paid operation was run for this pass.

## Decision

No changes to `DESIGN.md` or `.impeccable/design.json` are needed for this ordinary extension. Their established palette, native typography, flat regions, controls and fruit roles remain the source vocabulary used by the new screens. The November 4 section of `.impeccable/surfaces/ios-pantryplan-views.md` already records the new page strategy, sharing disclosure, actual-order boundary and verification limit; these feature-specific facts do not require new system-wide rules or tokens. Product status documentation is owned by the coordinating agent.

The only file written by this pass is `.impeccable/review/build005-documentation-check.md`. No implementation or design authority file was edited.

## Evidence checked

- `PRODUCT.md`: native iPhone audience and workflows; optional reviewed AI; deterministic quantities and totals; truthful fictional/recorded/unknown prices; unconnected Walmart; no invented integration or endorsement.
- `DESIGN.md`: normative light/dark token pairs and fixed filled-action pair; native type roles; layout, motion, shapes and components; four named rules; visual guardrails and the explicitly bounded prior screenshot evidence.
- `.impeccable/design.json`: schema 2, thirty color metadata entries with eight-step illustrative ramps, native typography metadata, no custom shadow or viewport breakpoint tokens, enabled-press motion, eight documentation-only component previews, and the matching Summer Fruit Table narrative. These previews and ramps are not production additions.
- `.impeccable/surfaces/ios-pantryplan-views.md`: incumbent THESIS, OWN-WORLD, STORY, FIRST VIEWPORT and FORM, plus the November 4 ordinary-extension contract. The new route extends Shop and Saved without replacing tabs or the selected identity.
- `ios/PantryPlan/Views/Theme.swift`: semantic pairs (lines 16–33), rounded native font helper and navigation title configuration (58–75), peach and flat regions (106–127), section headings/dividers (130–141), badge/message/disclosure/empty-state primitives (144–225), accessibility-size stack (228–239), button feedback and styles (244–293), and field/screen/tint helpers (295–309). The parent identifies this file as unchanged; current source agrees with the documented values and behavior sampled here.
- `ios/PantryPlan/Views/FruitMarks.swift`: unchanged native Canvas artwork; citrus/money, pear/household, apple/pantry and berry/dinner identity (1–6); body-relative scaling capped at 1.8 and decorative accessibility treatment (8–21); paired mark geometry (24–32). No raster was introduced by the extension.
- `ios/PantryPlan/Views/OrderHistoryView.swift`: list and detail implementation, described below.
- `ios/PantryPlan/Views/AIDraftViews.swift`, `ShopPantryViews.swift`, and `WeeksSettingsViews.swift`: current source, including sharing disclosure, both Orders entry points, Settings explanation, and continued use of incumbent styling.
- Supporting source sampled solely to establish state limits: `App/AppModel.swift` (order model ownership, draft context and invalidation, explicit request encoding) and `Core/OrderHistory.swift` (nil provider, normalized data, errors, validation and in-memory model); `Core/AIGateway.swift` request encoding was located by source search. Functional correctness remains with the separate source review and coordinator's checks.

## Source-to-system comparison

`OrderHistoryView.swift:8–25` uses the existing scrolling column, canvas helper, native inline navigation, refresh and platform push behavior. The disconnected and empty cases reuse the citrus-marked `EmptyStateView`; this is consistent with the money/order subject rather than a new illustration role. Lines 30–37 explicitly say orders are unconnected and explain that browser sign-in does not connect Pantry Plan. Lines 100–104 reuse the secondary button for the labeled external retailer link.

The future provider-loaded composition at lines 60–95 uses a full-width `PeachField` for Latest order, then `FlatSection`, rounded `SectionTitle` and `RowDivider` for Previous orders. Summary rows at lines 108–132 use existing ink, secondary ink, deep green, status badges, monospaced digits, a decorative native chevron, a 44-point minimum and combined accessibility children. Detail at lines 135–189 uses the same peach summary and continuous item rows, rounded title, native push and secondary link. This adds a screen expression, not a new card, shape, palette or type system.

`ShopPantryViews.swift:50–57` adds a native toolbar NavigationLink with a 44-point target and the accessibility label “Order history”; it remains reachable even when the shopping content is empty. `WeeksSettingsViews.swift:11–16` adds a visible “Store order history” label using the incumbent secondary button. Saved-week content remains separately labeled and uses its existing berry role.

`AIDraftViews.swift:103–125` retains the rounded composer question, existing field styling, secondary footnote copy and native `InfoDisclosure`. The new pre-send copy identifies household, dinner count and recorded pantry sharing, states that prices and store orders are excluded, and exposes positive ingredient amounts with units. `WeeksSettingsViews.swift:217–223` carries corresponding optional-AI and unconnected-store explanations. Existing request/review/failure/cancel actions retain their styles; the accessibility-size action placement remains in the scroll.

## States and practical limits

- Shipping Orders is `.notConnected`: `AppModel` owns `OrderHistoryModel()` and the model initializer defaults its provider to nil (`Core/OrderHistory.swift:112–116`). The external destination is `https://www.walmart.com/orders` (line 10). This pass inspected that literal; it did not independently reverify the URL on the network.
- Future-provider source covers loading placeholders, failure with retry/external link, latest/previous orders, empty results, read-only details and unavailable details. Distinct error copy covers unavailable service, expired sign-in, invalid returned data and timeout (`Core/OrderHistory.swift:51–59`). Redacted placeholders are hidden from accessibility and replaced by one loading label (`OrderHistoryView.swift:39–53`).
- Fake-provider list/detail data is visibly marked as test data (lines 10–11 and 145). Totals and line totals stay store-reported or explicitly unavailable; no app estimate is substituted. The model is in memory, with no shipping adapter, login, real order access or saved-trip fallback in the sampled source.
- AI sharing is attached to an explicit Get suggestions action (`AIDraftViews.swift:183–189`); `AppModel.requestAIDraft()` encodes the recorded pantry with the request (297–321). The context includes pantry and invalid pantry fields, and changed context clears the running/open draft with an explanation (178–201). This is source evidence, not a live-provider claim.
- The owner prohibits simulator use. No new Orders or expanded disclosure UI has been rendered or interactively reviewed here. Light/dark layout, accessibility text, VoiceOver, compact devices and actual browser handoff remain unverified for this extension. Older screenshots establish only the incumbent system and cannot accept these new states.

## Five-line system summary

Palette: adaptive canvas, peach regions, strawberry text/actions, deep green foregrounds and existing semantic status pairs; fixed strawberry fill with white labels.
Type ramp: native SF Rounded largeTitle/title/title3 headings and SF Pro body/subheadline/footnote/caption controls, retaining Dynamic Type and monospaced figures where implemented.
Layout and form: one scrolling column, full-width peach regions, flat rows and hairlines, existing 8/10/12-point local corners and native navigation/forms.
Motion and identity: native transitions; enabled custom presses scale to 0.96 over 150 ms with Reduce Motion respected; existing decorative fruit roles and Canvas art.
Named rules: Action Pair, Subject Mark, Native Type and Flat Region continue unchanged.

Not canonized or repaired: no new system divergence or pre-existing token/component drift was identified in the sampled source; unrendered extension behavior remains an explicit evidence gap, and neither that gap nor future-provider scaffolding is promoted into a design rule or shipping-integration claim.
