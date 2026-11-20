# Pantry Plan: next milestone proposal

**Prepared:** November 2, 2026, revised after Codex's review note · **Author:** Claude Code · **Status:** proposal for Codex and user review. Nothing here has been implemented, requested or sent.

## Conclusion

- **Do we already have it?** The budget and package math, yes. A store connection, AI and a retailer cart, no.
- **Store route:** Walmart OPD is the only route read that documents local prices before checkout, and its access is gated. Instacart's documented API returns a link, not prices, so it cannot check a budget before handoff.
- **Claim limit:** do not promise automatic budget accuracy until the live-store proof below passes.
- **Next build:** groundwork that needs no retailer approval: a price seam, an AI draft validator, then the user's Figma flow.

## What exists today

| Capability | State | Evidence |
|---|---|---|
| Pantry subtraction, whole packages, budget, full dinner coverage | Yes | `src/engine.js`, `src/planner.js`; 78 web tests per QA-002.md |
| Meal selection | Deterministic exhaustive search over 7 sample recipes | `src/planner.js:1` |
| Native port | Build and launch verified; simulator XCTest 0 executed | HANDOFF.md |
| AI, or any model call | No | No such calls in `src/` or `ios/PantryPlan` |
| Live prices, product matching | No; one fictional product per ingredient | `data/sample-catalog.js` |
| Retailer cart | No | No retailer calls in either app |
| Allergen or nutrition data | No, and none is claimed | `src/app.js:386` |

## Three things that get called "generating a plan"

| Term | What it does | Who owns the result | Have it? |
|---|---|---|---|
| Deterministic generation | Same inputs give the same plan, picked from a fixed library | Our tested code | Yes |
| AI meal suggestions | A model interprets requests and drafts candidates; untrusted until validated | Model, then validator | No |
| Retailer cart creation | Items reach the retailer's cart; the retailer decides final item, price and stock | Retailer and shopper | No |

## Store routes

Status for both: **access not requested, not granted.**

| Question | Walmart OPD | Instacart Developer Platform |
|---|---|---|
| Access | Impact Radius account, then an access request. A business manager assesses fit for a "private partnership network"; not every inquiry gets an answer | Key through an Instacart representative. Production key needs review and a demo; pending keys do not work |
| Local price returned to our app | **Documented.** Realtime call: 20 offers, 1 store, 1 ZIP. Also hourly deltas and daily snapshots | **None documented.** Response is `products_link_url`; "price" does not appear on the reference page. Prices appear only inside Instacart's pages and checkout |
| Store choice | `storeIds`, `zipCode`. ZIP defaults to San Bruno if omitted, so it must be pinned | Shopper picks. **Docs conflict:** FAQ says directing users to a specific merchant is unsupported; recipe tutorial says `?retailer_key=` sets a default. The key is organization-level, not a store |
| Is Walmart available? | Yes, by definition | **Unknown; never assume.** Docs do not mention Walmart. Only the nearby-retailers lookup for a real postal code can show it, and it needs its own key |
| Product and package | Feed has `offerId`, `upc`, `gtin`, free-text `size`, `unit`, `priceUom` (Each, Weight, Each_Weight). We would map ingredient to offer. Grocery coverage untested | Endpoint reference: `name` is the search term, with optional `product_ids` or `upcs` (one or the other). **Docs conflict:** the FAQ says partners send only the product name and SKUs are unsupported, so name-only is not universal. This document follows the endpoint for request fields; real behavior is untested. FAQ also says quantity match is not guaranteed. Chosen package is not returned |
| Stock | `availability`, `availableQuantity`, `maxQuantity`. The doc example pairs NOT_AVAILABLE with quantity 3, so meaning needs confirming | Shown to the shopper; not returned to us |
| Substitutions | Not documented on pages read | No policy on pages read |
| Price timestamp | Realtime has none, so we would record fetch time. Snapshot has `updateTstamp` | Not applicable |
| Cart route | Intro names an "Add To Cart service"; feed has per-item `affiliateAddToCartUrl`. No Add To Cart page in the OPD menu. Multi-item and chosen-store behavior unknown | Hosted page; shopper selects store, adds to cart, checks out |
| Rate limits | Not stated on pages read | Exist; number not stated |
| Terms | Governing agreement unclear (see WALMART-FEASIBILITY.md) | Dated July 3, 2024; defines product prices as Merchant Content. Storage rights need legal reading |
| Brand rules | Not found on pages read | Approved button text and styling; no "partner" wording |

### Three totals, never merged

| Number | Source | Required label |
|---|---|---|
| Estimated items subtotal | Our engine, using dated store prices | "Estimated, [store], as of [time], before tax and fees" |
| Retailer cart subtotal | Retailer, after handoff | Retailer's number |
| Checkout total | Retailer; adds tax, fees and any changes | Final. The affiliate agreement says Walmart's checkout price governs |

## Recommended live-store proof

Run only after written Walmart approval: one store, one ZIP, one 3-dinner plan for 2 people, on three separate days. Ingredient-to-offer mapping is hand-reviewed. Variable-weight items and unparseable sizes block rather than guess. The user compares against their own Walmart cart; Claude does not sign in or buy anything.

**Pass (proposed):**
- Every line has an offer, size, price and fetch time, or visibly blocks the total.
- The cart holds every planned line at the planned package and quantity.
- Cart pre-tax subtotal is within ±2% of the estimate on all three days, with each difference explained.
- Stock failures are shown, not hidden.

A pass supports "the estimate matched for this store and these items," not general accuracy. If Walmart has not replied after 30 days (proposed), the user decides next steps; recorded-price mode stays and scraping stays out. Instacart is a separate handoff test only if the lookup returns a store the user actually wants; it cannot replace this proof.

## Walmart partner draft

Moved to [WALMART-APPLICATION-DRAFT.md](WALMART-APPLICATION-DRAFT.md). It is still unsent.

## AI architecture

| Step | Owner | Rule |
|---|---|---|
| 1. Interpret request | Model | Schema-checked preferences and exclusions; ambiguity asks the user |
| 2. Draft candidates | Model | Adapts vetted recipes. Outputs ingredient IDs, quantities, servings; never prices, totals or package counts |
| 3. Validate | Code | Unknown ingredient, bad unit or out-of-range quantity rejects the draft. No silent repair |
| 4. Apply exclusions | Code | Matches user-named ingredients on structured data |
| 5. Map to products | Code plus reviewed table | Missing match or size blocks a confident total |
| 6. Plan and price | Existing engine | Pantry, packages, budget, coverage and unknown-price rules unchanged |
| 7. Review | Shopper | Sees an AI-adapted label, every item and the estimate before checkout |

- **Exclusion is not allergen safety.** The filter removes named ingredients from recipe data. It cannot see product labels or cross-contact, so copy stays "check labels," with no allergen-free claim. No nutrition or recipe-safety validation is invented here.
- **Scaling constraint.** Exhaustive multiset search is practical only for small candidate sets. Seven dinners means C(n+6, 7) candidates: 1,716 at 7 recipes, 116,280 at 15, 232 million at 50. A larger library or AI-generated candidates needs a bounded shortlist or a different solver. "Cheapest plan" may only describe the recipes actually searched.
- **Recipes.** Start from vetted sources plus AI adaptation. Arbitrary generated recipes wait for a food-safety review process. The Copyright Office says a mere ingredient list is unprotected, while substantial directions or collections may be protected. USDA MyPlate Kitchen is a candidate; its reuse terms were not confirmed. Gaps: per-source permission, legal review, kitchen testing and cups-to-grams conversion. "Vetted" describes the source only.

## Home Qwen versus hosted provider

**Decided after this proposal:** a hosted API is the primary shopper-facing route, and home Qwen is an optional development adapter. See [BUILD-003.md](BUILD-003.md).

Architecture comparison only; hardware is user-reported and no model specs are assumed.

| Factor | Home Qwen | Hosted provider |
|---|---|---|
| Reachability | Only while PC, home network and tunnel are up | Depends on provider availability |
| Uplink and latency | Home upload plus GPU queue; measure | Network plus provider queue; measure |
| Auth and credentials | Outbound private tunnel from home to our gateway; no public port | Provider key held on our gateway; never in the app |
| Reliability | One machine, no failover | Outages, rate limits, model changes |
| Energy and cost | Electricity and wear, including idle | Usage bills, unknown until measured; no commitment now |
| Privacy | We operate the security | Apple 5.1.2(i): disclose and get explicit permission for third-party AI |
| Fit | Development, evaluation, offline recipe batches | Shopper-facing requests, if evaluation passes |

Recommended shape: **app → our gateway → pluggable provider adapter → home or hosted.** The same golden test suite judges both. The validator and engine stay outside the provider. With no model reachable, the deterministic planner still works.

## Screen proposal

Today Plan, Shop, Pantry, Prices and Weeks are equal tabs, which places typing-heavy screens beside the main job. **Hypothesis to test: three main tabs, Plan, Pantry and Cart.** First run goes through Setup to a plan, with Pantry optional. Cart also offers "I have this," when pantry edits change the money. Prices come from the selected source, with typing only when none exists. The user's frames do not exist yet, so no UI rewrite should start before they do.

| Frame | Place | Job | States to design |
|---|---|---|---|
| Setup | First run | Store, household, budget, preferences | First run; no store connected; invalid budget; exclusions entered |
| Plan | Main tab | See full dinners and budget status | Planning; within budget; over budget with overrun; price unknown; demo label; AI unavailable |
| Pantry | Main tab | Optionally record what you own | Empty by default; invalid amount blocks planning; item used in plan |
| Cart | Main tab | Confirm packages, mark what you have, check off items, hand off to the store | Estimate with store and time; stale price; missing price; out of stock; tax and fees note; checklist progress; route unavailable; partial handoff; link failed; retailer total is final |
| Meal detail and swap | Under Plan | Understand, swap, undo | Source label; AI-adapted label; total changes; no valid swap; undo |
| Store-match correction | Under Cart | Review or replace a matched product | Suggested match; wrong package size; no match blocks total; correction changes total |
| Secondary | Settings level | Saved weeks, recorded prices, settings | Empty; saved snapshot unchanged; restore error |

**Task tests** (5 grocery shoppers; proposed pass is 4 of 5):
1. "Plan dinners for your household this week": reach a reviewed Cart within 5 minutes, without typing pantry items or prices.
2. "Replace a meal you don't want": swap it, then correctly state the new total and budget status.
3. "What will you pay?": given one wrong store match, one missing price and one unavailable item, correct the match, then say what is estimated, what is missing and what the retailer decides.

## Next 3 implementation tasks

| # | Task | Depends on | Pass criteria |
|---|---|---|---|
| 1 | **Store quote seam, fixtures only.** Add live source, store ID, offer ID, fetch time and availability. Parse dollars to integer cents and `size` to base units; variable-weight or unparseable items block | User approval for one logic-test run (below) | 78 web tests and new fixture tests pass; native run reports real counts; no network code; never falls back to demo prices |
| 2 | **AI draft contract, no model.** Schema, validator, exclusion filter, bounded shortlist | Task 1 product mapping | Malformed drafts, unknown ingredients, bad quantities, excluded items and model-supplied prices are rejected; a valid draft gives the same basket as the same recipe entered by hand; results for the 7 samples unchanged; search stays within the shortlist bound; "cheapest" wording names the searched set |
| 3 | **Flow from the user's Figma frames**: Plan, Pantry and Cart tabs, subordinate screens, handoff stubbed | User's actual frames; tasks 1–2 for states | QA-002 fixes, swaps, undo, checklist and saved-week isolation preserved; the 3 task tests are run and reported; the tab hypothesis is kept or revised from the results |

**Gates outside these tasks:** the user decides whether to send the Walmart draft; the live proof needs written approval; the gateway and provider adapter need separate approval.

**Native test finding:** `ios/Package.swift` and `ios/scripts/run-logic-tests.sh` run native Core and AppModel tests on the Mac with no simulator. HANDOFF.md does not list them, and no `logic-tests.log` or `build/spm` exists, so no run is recorded. A run would neither test the views nor explain the simulator stall. Not run.

## Honest unknowns

- Whether Walmart accepts a pre-launch applicant, plus fees and response time.
- Real grocery coverage, `size` quality and estimate-to-cart accuracy; no API has been called.
- Whether budget comparison counts as restricted price tracking; this needs Walmart or a lawyer.
- Which retailers Instacart offers in the user's area, whether shopping-list links honor `retailer_key`, and how UPC or product-ID lines behave in practice.- Model quality, latency and cost; retention and willingness to pay. None are measured.

## Sources

Read November 2, 2026, unless noted. Walmart pages were read signed-out in a browser, with no form, request or API use; this also confirms rows 1–2 of WALMART-FEASIBILITY.md.

| Source | Used for |
|---|---|
| [Walmart OPD introduction](https://www.walmart.io/docs/opd/stores-recipe/grocery-introduction) | Access, Add To Cart mention |
| [Walmart realtime pricing](https://www.walmart.io/docs/opd/stores-recipe/catalog-pricing-and-availability-realtime) | Limits, fields, San Bruno default |
| [Walmart catalog snapshot](https://www.walmart.io/docs/opd/taxonomy/catalog-product-snapshot) | Package fields, cart URL |
| [Walmart price snapshot](https://www.walmart.io/docs/opd/taxonomy/catalog-pricing-and-availability-snapshot), [deltas](https://www.walmart.io/docs/opd/taxonomy/catalog-pricing-and-availability-deltas) | Daily and hourly feeds, `updateTstamp` |
| [Walmart affiliate agreement](https://affiliates.walmart.com/terms), [I/O terms](https://walmart.io/termsandcondition) | Read November 1 (see WALMART-FEASIBILITY.md); not re-read |
| [Instacart shopping list API](https://docs.instacart.com/developer_platform_api/api/products/create_shopping_list_page) | Supported request fields, link-only response; page date not captured |
| [Instacart FAQ](https://docs.instacart.com/developer_platform_api/faq) (updated May 14, 2026) | Name-only and SKU wording (conflicts with endpoint), quantity, merchant limits |
| [Instacart recipe tutorial](https://docs.instacart.com/developer_platform_api/guide/tutorials/create_a_recipe_page), [nearby retailers](https://docs.instacart.com/developer_platform_api/api/retailers/get_nearby_retailers) | `retailer_key`, lookup |
| [Instacart API overview](https://docs.instacart.com/developer_platform_api/api/overview), [approval](https://docs.instacart.com/developer_platform_api/guide/concepts/launch_activities/approval_process), [pre-launch checklist](https://docs.instacart.com/developer_platform_api/guide/concepts/launch_activities/pre-launch_checklist/) | Keys, review, demo, brand rules |
| [Instacart terms](https://docs.instacart.com/developer_platform_api/guide/terms_and_policies/developer_terms) (dated July 3, 2024) | Merchant Content |
| [U.S. Copyright Office FAQ](https://www.copyright.gov/help/faq/faq-protect.html) | Recipe protection; not legal advice |
| [USDA MyPlate cookbooks](https://www.myplate.gov/myplatekitchen/usda_cookbooks) | Candidate source; terms unconfirmed |
| [Apple App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/) | 5.1.2(i), third-party AI |
