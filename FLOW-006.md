# FLOW-006 — proposed Pantry Plan journey

Prepared November 4, 2026 from research/GROCERY-FLOWS-2026-11-04.md. Status: implementation-ready flow proposal, **not built or visually accepted**. Codex owns development under the owner's current arrangement. The owner requested research to incorporate useful grocery-app flows; this document separates current code, recommendations and integration requirements.

## Product decision

Pantry Plan should help a household go from a dinner goal to a shopping list it can understand and use. Preserve its fruit identity and four tabs: Plan, Shop, Pantry and Saved. Keep actual store Orders reachable from Shop and Saved; do not replace them with checked-list history.

The retailer apps supply patterns for shopping context, cart review, replacements and order recovery. Mealime and AnyList supply planning/list patterns. Our proposed ordering is a hypothesis for our users, not a claim that one competitor has the universally best flow.

```mermaid
flowchart TD
  A[Household, dinners and dinner budget] --> B[Review a dinner plan]
  B --> C[Review pantry amounts used by this plan]
  C --> D[Shopping list and package estimate]
  D --> E{How will you shop?}
  E --> F[Use grouped checklist in store]
  E --> G[Share or copy the shopping list]
  E --> H{Approved retailer connection?}
  H -->|No| I[Explain connection limit; keep list usable]
  H -->|Yes| J[Confirm retailer and fulfillment context]
  J --> K[Review matched products, quantities and exceptions]
  K --> L[Continue to retailer checkout]
  L --> M[Handoff pending; no order assumed]
  M -->|Supported retailer confirmation| N[Actual order and history]
  M -->|No confirmation access| O[View orders at retailer]
  N --> P[Repeat as a new reviewed draft]
  P --> J
```

A shopper can select a supported store earlier. However, an estimate must not become store-specific until its exact quote context is established. Multi-retailer delivery is not the first integration scope. The initial local path remains useful while access is unresolved.

## 1. First use: make a dinner plan

**Current:** Plan has household/budget summary, Edit week, deterministic planning and optional AI. Pantry starts empty; its full entry surface contains the sample ingredients. No onboarding sequence is implemented.

**Proposed:** show a compact first-run setup within Plan: people, one-to-seven dinners, and dinner-ingredient budget. Explain that the budget is for dinners and excludes taxes/fees. Offer optional pantry entry without making people fill a whole inventory first. Let them create a plan before a retailer account is requested. This adapts Instacart's documented pre-checkout account deferral to our planning task. [Instacart ordering](https://www.instacart.com/help/section/odpar8/360039163432)

**Primary action:** Plan my dinners. Existing deterministic planning stays available when AI is disconnected. Remember valid settings; returning users land on their current plan rather than restarting setup. No forced subscription, store signup or lengthy preference interview in this first step.

**Acceptance:** invalid money/quantity entries remain visible; a skipped pantry is empty, not populated with assumed staples. The result covers the selected dinner goal or states a real failure. No dinner is dropped to satisfy a budget.

## 2. Plan: understand and edit dinners

**Current:** continuous dinner rows, named swaps, undo, a budget/source summary, pantry route and optional AI review. Rows do not provide a complete cooking-detail experience; the seven sample recipes have no validated preparation instructions.

**Proposed:** retain the current composition. Tapping a dinner opens a detail push with servings, quantities, source and an explanation of where its ingredients appear in the shopping list. Change meal and undo remain explicit. Add cooking steps only after content is permitted and vetted; do not invent preparation times or nutrition to fill a design. Mealime's planning/ingredient explanation is a useful pattern, not a content license. [Mealime guide](https://support.mealime.com/article/151-getting-started-guide)

**Primary action after review:** Review shopping list. Keep meal price attribution careful: shared ingredients and package rounding mean individual meal prices must not be invented by dividing the cart in a misleading way.

**AI path:** request/preferences → validate suggestions → shopper keeps/drops suggestions → ordinary planner creates the complete dinner plan. Clearly distinguish a candidate pool from the actual number of dinners. Keep the existing plan unchanged until the accepted plan replaces it. Pantry sharing remains disclosed and changes invalidate old requests/reviews, as implemented in BUILD-005.

**Acceptance:** a meal change updates the actual package basket; undo restores the previous result. A detail view never presents unvalidated samples as a tested cooking method. AI cannot supply prices or retailer products.

## 3. Pantry review: reduce entry to the relevant items

**Current:** exact g/ml/count quantities saved locally, immediate basket recomputation, no automatic pantry deduction. AI now receives the validated positive amounts when requested.

**Proposed:** add a focused review of ingredients used in the current plan. For each, show required amount, amount recorded at home and remaining amount to buy, with a direct amount editor. Keep the full searchable Pantry tab for maintenance. A shortcut must not silently replace an unknown quantity with a fabricated exact inventory amount.

**Acceptance:** quantities stay whole base units; invalid typed values block planning rather than falling back to the last saved value. Pantry is subtracted once across all dinners. Shopping checkmarks and cooking do not silently alter stock. Equivalent formatting does not invalidate an AI review; a real amount change does.

## 4. Shop: make the list usable in a grocery aisle

**Current:** an alphabetic purchase checklist, whole-package quantities, source labels, progress and expandable basket information. No general extra-grocery item editor or share/copy list action is implemented in the native screen.

**Proposed first pass:** group existing purchase lines by grocery department, retaining current monetary and checkbox identities. Show pending vs checked items clearly. Expose why an ingredient is needed through an on-demand detail: associated dinners, required quantity, pantry used, packages bought, leftovers and price provenance. Add a native share sheet and a plain-text copy action containing the list's quantities and an appropriate estimate/source disclaimer. Category organization and recipe linkage follow the documented list patterns. [AnyList lists](https://www.anylist.com/lists), [Mealime list](https://support.mealime.com/article/75-how-the-grocery-list-works)

**Primary actions:** use the checklist in store; share/copy the list; or continue to a supported online store. Copy/share is a manual user-controlled transfer, not proof that products reached a retailer cart.

**Later extras:** allow ordinary groceries outside dinner recipes, but define their quantity/price accounting first. If an extra lacks a price, an all-items total is incomplete. Keep dinner subtotal distinct from extras and do not imply a dinner-only budget covers the entire household's food.

**Acceptance:** grouping changes no quantities or cents; checkbox identity still includes price source/package. The copied text does not include keys, private order records, account information or hidden personal notes. Unknown totals remain incomplete. Department names are categories, not asserted aisle numbers at an unconnected store.

## 5. Store matching: show what will actually be bought

**Current:** store quote contracts/readiness and disabled unconnected handoff exist. There is no approved real matching, quote or cart adapter.

**Proposed after access:** confirm the provider's actual location/fulfillment context. Present the ingredient need beside the matched retail product, package size, number of packages, price source and availability. Put unmatched, unknown-size, unavailable and stale rows in a clearly actionable attention section. A different product choice reruns ordinary arithmetic and exposes any budget change.

Keep change-meal, product selection and retailer-after-order substitution as separate actions. The shopper should understand both the food plan and the purchased package. Do not silently let a store change remove an ingredient from a dinner. [Instacart cart changes](https://www.instacart.com/help/section/2114054412), [Target replacement choices](https://www.target.com/help/articles/delivery-options/drive-up-order-pickup)

**Acceptance:** a store/fulfillment change invalidates dependent matches/quotes; variable-weight products stay uncertain until a supported rule/data source resolves them. An unknown price is never zero. Every dinner requirement remains represented, including unresolved ones. Price uncertainty does not block using an ordinary manual list, but it blocks confident budget claims.

## 6. Handoff: keep checkout ownership clear

**Current:** actual checkout is unavailable. External Orders opens the verified retailer purchase-history page; it is not a cart-creation integration.

**Proposed after access:** the action should identify the retailer and say what continues there. Preserve the plan if a link fails, the user cancels, or no installed retailer app is available. Only record handoff progress until a supported confirmation says an order exists. Never show an order-success screen simply because a URL opened.

For an Instacart hosted-list integration, its guide explicitly includes store/product review on Instacart before checkout. Do not present this path as if all packages were already confirmed inside Pantry Plan. Its broader in-app checkout wording needs an explicit endpoint/entitlement review before we choose a different architecture. [Hosted-list guide](https://docs.instacart.com/developer_platform_api/guide/concepts/shopping_list), [developer introduction](https://docs.instacart.com/developer_platform_api/)

**Acceptance:** quantity matching is tested against real cart results after approval; partial matching is disclosed. Retailer cart amount, payment authorization and final charge never overwrite the app estimate as though they were identical.

## 7. Orders: actual purchases, with a useful return path

**Current:** BUILD-005 provides unconnected, loading, empty, failure and future provider-backed latest/previous/detail states. No real order-history provider is configured. Records remain outside the plan backup and AI request.

**Proposed after access:** keep the latest actual order prominent, earlier orders chronological and details source-reported. Add only supported receipt/status/help links. The owner explicitly rejected completed shopping lists as substitutes for real orders. No imported receipt feature is assumed authorized as an alternative source in this proposal.

**Repeat path:** choose items to buy again → refresh store/product context → review a new cart → retailer checkout. Do not automatically buy or recycle old prices. Walmart and Instacart both document a cart review in their repeat-purchase journeys. [Walmart reorder](https://www.walmart.com/help/article/reorder/8c2a6854a3e9428faa93836347c46dd2), [Instacart ordering/reordering](https://www.instacart.com/help/section/odpar8/360039163432)

**Acceptance:** disconnected, expired authorization, failed fetch and genuinely empty response are distinct. A provider/account change clears private memory and rejects late replies. Order status is never inferred from the shopper checking items off. Unsupported refunds/cancellation/tracking actions stay at the retailer.

## 8. Returning the following week

**Current:** saved weeks are isolated snapshots with their own historical price data and checks; opening them does not replace the current plan.

**Proposed next:** offer a clearly named reuse-plan action that copies meal choices into a new draft using current household, pantry and price inputs. Preserve the original snapshot. Meal favorites can speed selection without implying a purchase. Consider an unscheduled meal queue before committing to a full calendar, adapting AnyList's documented separation between collecting meal ideas and choosing dates. [AnyList queue](https://help.anylist.com/articles/meal-plan-queue/)

Real-time household collaboration and calendar synchronization are later work with their own auth/sync requirements. A share/export action should not be labeled as live shared editing.

## Build sequence and gates

| Slice | Deliverable | Definition of done |
| --- | --- | --- |
| A — useful without retailer access | Short first-run setup, clear dinner-budget scope, review-shopping action, department grouping, share/copy list | Existing arithmetic/check identities preserved; usable list without account; current native UI checked when the owner authorizes a trial |
| B — dinner understanding | Meal detail, ingredient-to-meal explanation, focused pantry review | Exact existing quantities; truthful source/content states; cooking content gate closed before a functional cooking flow ships |
| C — repeat value | Reuse-plan draft and favorites | Old snapshot unchanged; current inputs applied; no stale price reuse or accidental purchase |
| D — real purchasing | One approved retailer's matching, quote and reviewed handoff proof | Correct store/context/packages/quantities; missing/stock/price cases handled; real user-reviewed retailer cart comparison |
| E — real order lifecycle | Authorized order history and supported repeat flow | Actual source records and statuses; account scope/revocation; no fabricated confirmation; tests plus a bounded real integration trial |

A–C can be developed without a store business account. D–E need supported access; a parent's account is not assumed to make an integration permitted. No paid call, public deployment, new account or simulator run is authorized merely by this planning document.

## Validation plan

Propose six task sessions: two solo shoppers, two couples and two family shoppers. No recruitment messages have been sent. The following are proposed targets, not achieved results:

1. At least five of six reach a usable dinner list in four minutes without filling the full pantry or creating a retailer account.
2. All six can explain what the budget includes, whether prices are demo/recorded/live, and why an incomplete amount is not a final checkout total.
3. At least five of six can change one dinner, inspect the effect and undo without losing their plan.
4. All six notice an intentionally unavailable ingredient and understand which dinner needs attention; none mistakes a dropped product for complete meal coverage.
5. All six distinguish sharing a list, opening retailer checkout and actually placing an order.
6. With an approved fixture state clearly labeled as test data, users can find the latest order and receipt/help route without confusing Saved plans with purchases. This tests navigation only, not retailer integration.

Also test large text, dark appearance, keyboard behavior, screen-reader order and a smaller supported iPhone after simulator/hardware testing is authorized. Source review and a compile do not substitute for these visual/interaction checks.
