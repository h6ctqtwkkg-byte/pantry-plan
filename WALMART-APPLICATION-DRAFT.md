# Walmart partner application draft

**Status: UNSENT.** Updated November 4, 2026. Owner authorized starting the access process. Official affiliate signup was opened and leads to Walmart sign-in; user authentication is pending. No application, terms acceptance, credential entry, account creation or grocery API request has been submitted by Codex.

Walmart documents an access request followed by a business manager's assessment, and says it may not answer every inquiry (see [OPD introduction](https://www.walmart.io/docs/opd/stores-recipe/grocery-introduction), read signed-out November 2, 2026). The owner has now authorized applying. Walmart still requires an Impact Radius account first; private-partner approval is separate and not guaranteed.

## Fill in before any use

- Legal applicant name and contact details
- Expected launch timing and volume, if known. Do not estimate these without evidence.
- Confirm each statement below still describes the app at the time of sending.

## Use description

> **What exists today.** Pantry Plan is a pre-launch dinner-planning app, currently a local prototype with no public release. A person enters household size, number of dinners, budget and what they already have. The app plans dinners from a sample recipe library, subtracts their pantry and rounds up to whole packages. Prices are either clearly labeled fictional demo values or prices the person recorded themselves. "Walmart" appears only as a store label the person can choose. The app has no connection to Walmart and shows no Walmart data.
>
> **What we would like to build, if approved.** A shopper would choose a specific Walmart store. The app would show a dated estimated item subtotal from Walmart's store-level price and availability data, then send the reviewed items to the shopper's Walmart cart, where Walmart's checkout total governs. Items without a confirmed match, price or availability would stay marked as unconfirmed, not counted as free.
>
> We would not scrape, resell data or complete purchases.
>
> Applicant: [legal name]. Contact: [contact]. Expected launch and volume: [not yet known].

## Questions

| Topic | Question |
|---|---|
| Approval | Does a pre-launch app qualify? What entity, traffic or launch evidence is required, and are there fees? |
| Terms | Which agreement governs OPD today? |
| Permitted use | May a planner compare a basket estimate to a household budget? Is that restricted price tracking? |
| Package data | Is `size` reliably present for grocery? How should Weight and Each_Weight items be priced? |
| Caching | May price, availability and catalog data be stored, where and for how long? May a saved week keep the price it showed? |
| Rate limits | What limits apply to realtime, deltas and snapshot? |
| Price timestamp | Is there an as-of time for realtime prices? What display wording is required? |
| Cart handoff | Where is Add To Cart documented? Does it support multiple items, quantities and a chosen store? |
| Stock | How should `availability` and `availableQuantity` be read, and how do substitutions affect totals? |
| Attribution | What wording, links and branding are required? |
| Actual order history | Separately from product/cart access, is there a supported, shopper-authorized consumer purchase-history API? What account authorization, scopes, review, data-retention and revocation requirements apply? Seller order management or cart creation alone would not fulfill this need. |

## What this draft must not say

- That Pantry Plan has users, revenue or retention. None has been measured.
- That Walmart prices are shown today, or that a shopper can pick or connect a Walmart store today. The app has only a store label, and its demo prices are fictional.
- That the app's AI or budget estimate has been verified against a real store or checkout.

## Current verified route — November 4, 2026

1. https://affiliates.walmart.com/ → Sign up currently redirects to Walmart identity sign-in at identity.walmart.com. User enters private sign-in or account creation details directly.
2. Walmart OPD documentation says all third parties must first set up an Impact Radius account. Affiliate enrollment alone does not establish OPD access.
3. https://www.walmart.io/docs/opd/stores-recipe/grocery-introduction → Request Access → https://www.walmart.io/subscriptionrequest/OPD currently redirects signed-out users to walmart.io/login. Walmart says a business manager assesses private partnership fit and may not respond to every inquiry.
4. Request localized catalog, store-specific pricing/availability and Add To Cart scope; confirm permission for budget-planning use, display/caching limits and saved prices before production integration. No assumed approval time, entitlement or live-data claim.

## Ready-to-copy product description

Pantry Plan is a pre-launch native iPhone grocery and dinner-planning app for individuals, couples and families. Shoppers enter household size, dinner count, budget and pantry quantities. The app aggregates ingredients, subtracts pantry quantities and rounds purchases to whole packages. The local prototype currently uses clearly labeled fictional demo prices or shopper-recorded prices; it does not show live Walmart data. We request OPD access to match ingredients to products at a shopper-selected Walmart store, display permitted current price and availability estimates, and let shoppers review items before handing them to their Walmart cart through Add To Cart. Walmart would handle checkout, payment and fulfillment. Please confirm eligibility for a pre-launch app and permitted budget-planning, caching, attribution and cart-handoff usage. Launch date and usage volume have not yet been established.

The native frontend has completed a bounded design review; this is not evidence of a public launch, traction, production readiness or retailer/provider acceptance. Applicant legal name, contact and any required public property URL must be supplied truthfully by the owner.

November 4 update: owner reports signup is blocked by the school network; defer until an allowed connection is available. The owner also requested actual store order history. The app has an unconnected Orders page and links to Walmart's official Purchase History; it does not retrieve orders or possess consumer order-history permission. Ask the separate question above rather than promising OPD approval includes that capability. No application has been sent.
