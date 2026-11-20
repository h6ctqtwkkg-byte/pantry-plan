# Walmart pricing feasibility (VALIDATE-001A)

**Decision date:** November 1, 2026
**Status:** Accepted by Codex as a research checkpoint. Live access and permitted use remain unresolved.

## Access route rechecked November 2, 2026

Codex directly read the rendered official OPD introduction again. It still requires an Impact Radius account first, followed by Request Access and a discretionary private-partnership assessment; Walmart may not answer every inquiry. The Request Access link is `https://walmart.io/subscriptionrequest/OPD`; signed out, it redirects to `https://walmart.io/login` with Walmart, Walmart Business and Supplier/Retail sign-in options. The form fields have not been seen behind that login.

The official affiliate entry point is `https://affiliates.walmart.com/` → Sign up (`/account/login`, then Walmart identity sign-in). Its FAQ says Impact Radius is its affiliate provider and eligibility is discretionary. Affiliate approval does not establish OPD access. Do not apply the affiliate homepage's “within a day” marketing to the separate private API review.

Practical order: user signs into/sets up the official affiliate flow and completes its required agreement personally; request OPD access using the pre-launch use description and questions in WALMART-APPLICATION-DRAFT.md; obtain written confirmation of permitted budget-planning use, store quotes and cart handoff, plus credentials/documentation; then implement and verify one exact-store basket. No application, login, agreement or contact was submitted in this recheck. Applicant identity/contact and any public app/demo URL remain to be supplied by the user if requested by the form.

## Decision

- **Possible official route exists.** Walmart.io publicly documents a localized grocery pricing and availability capability by store or ZIP code.
- **Access and use permission are gated and unresolved.** Access needs affiliate setup plus a request that Walmart decides at its discretion. The current terms for this program are not established.
- **No live integration now.** Nothing has been requested, signed up for, accepted or called.
- **The goal stays low-effort automation.** A manual-price test is optional. It only measures usability and typing friction while access is unresolved. It is not a pivot to a manual bookkeeping product.

## Evidence (checked Nov 1, 2026)

Walmart.io pages render with JavaScript. Claude's automated fetcher received only page metadata for rows 1–3, so those observations come from Codex's direct signed-out reading in Chrome. They have not been re-confirmed independently by Claude. Codex also independently checked rows 4–6 against official pages. No form, checkbox, request, account or API call was made.

| # | Primary source | What it says | Documented capability | Approval / access | Terms / unknowns |
|---|---|---|---|---|---|
| 1 | https://www.walmart.io/docs/opd/stores-recipe/grocery-introduction | Describes localized grocery pricing and availability by ZIP/store. Requires Impact Radius affiliate setup and a request assessed by Walmart business managers for a private partnership network. | **Documented**: localized grocery price and availability | **Gated**: affiliate setup plus a discretionary request; response and approval not guaranteed | Eligibility criteria, timeline and fees unknown |
| 2 | https://www.walmart.io/docs/opd/stores-recipe/catalog-pricing-and-availability-realtime | Real-time offer price and availability using `storeId` / `zipCode`. OAuth credentials required. Max 20 offers, 1 store and 1 ZIP per request. ZIP defaults to San Bruno if omitted. Fields include `currentPrice.currentValue.currencyAmount` and availability. | **Documented**: per-store real-time price and availability | OAuth credentials required; none received or tested | **Untested**: actual access, grocery coverage, package-size data, accuracy against shelf/checkout, latency, reliability, rate limits |
| 3 | https://walmart.io/termsandcondition | Last updated Sep 30, 2020. Access paragraph limits use to affiliate advertising unless Walmart gives express written permission. References LinkShare, a former affiliate network. | — | — | **Unclear**: which terms govern this program (called OPD in the Walmart.io doc URLs) today; whether a meal planner showing a budget-checked basket is permitted; caching/storage of prices. The page's 5,000/day limit and commissions are **not** confirmed to apply to this program. |
| 4 | https://affiliates.walmart.com/terms (Operating Agreement, "Last updated June 2026") | Sections 3 and 8 restrict tracking/alert features and redistribution, prohibit scraping, and require Walmart-supplied accurate prices with Walmart checkout prices governing discrepancies. Section 24 protects nonpublic program information, including certain pricing/sales information; this is not a statement that all public product prices are confidential. | — | Signed affiliate agreement | Whether a budget basket counts as price tracking needs Walmart's or a lawyer's interpretation |
| 5 | https://affiliates.walmart.com/faqs | Program runs through Impact Radius; Walmart determines eligibility "at our sole discretion" and may remove sites "for any reason." | — | Application and approval | Grocery commission eligibility not stated |
| 6 | https://developer.walmart.com/us-marketplace/docs/integrate-with-marketplace-apis | Marketplace APIs manage a seller's own listings, prices and repricing. | Seller-side only on this page | Seller or approved Solution Provider | Not a consumer store-price source as described; catalog-search scope not read |

**Not used as evidence:** third-party scraper or vendor pages, and blog summaries. Scraping is outside the project scope; the affiliate agreement also prohibits it. These are observations about the cited text, not a determination of which agreement governs a future OPD partnership.

## Next steps (max 3)

1. **Decide whether to apply (user decision, not taken yet).** Before applying, write a one-paragraph use case, a data-handling statement (no resale, show price date, link to Walmart) and a list of questions. The questions are the governing terms, permission for a budget basket, grocery package-size coverage, caching, rate limits and attribution. The user, or Codex with the user's authorization, decides whether to begin Impact Radius setup and the request.
2. **Prepare the integration seam without calling Walmart.** Define a `PriceSource` interface in the app (price, package size, store ID, observed-at, source) so the sample, manual and future Walmart sources plug into the existing engine unchanged. No credentials and no network code.
3. **Optional manual-price friction test** (below). Run it only if it helps decide whether automation is worth the approval effort.

## Optional manual-price test: limits and success criteria

**Purpose:** measure usability and typing friction, not pricing accuracy at scale, and not a product direction.

**Limits it cannot overcome:**
- Prices are only what the user observed on a date: no current price, stock, rollback, other stores, or online vs in-store parity.
- Tax, deposits and fees are not modeled.
- Receipt abbreviations need human matching.
- Data stays on the device. No receipt photo upload or OCR without a separate privacy/architecture decision, because receipts can contain store address, partial card data and transaction IDs.

**Hypotheses, not observed:** first-week entry of about 15–25 items takes roughly 10–15 minutes; later weeks take a few minutes of confirmation. These must be measured.

**What to measure (3–5 Walmart shoppers, one real week each):**
- Time and number of fields typed to reach a first usable basket, and to update in week 2.
- Pre-tax estimate vs actual receipt for items bought as planned.
- Self-reported willingness to repeat manual entry vs wanting automatic prices.
- Drop-off point, if any.

**Success criteria (proposed thresholds, hypotheses):**
- At least 3 of 5 participants reach a usable basket in 15 minutes or less.
- Week-2 update takes 5 minutes or less for those who return.
- Pre-tax estimate within ±5% of receipt for matched items for at least 3 of 5.
- **Interpretation:** if the planning is valued but typing is the main complaint, that supports pursuing the Walmart application. If planning is not valued even with prices supplied, reconsider the product before investing in automation.
