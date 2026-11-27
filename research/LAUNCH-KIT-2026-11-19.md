# Launch kit: real prices, testing, the App Store, partners, money

## First App Store submission

The intended public version is **Easy Dinners 1.0**, with English (U.S.) metadata and the Food & Drink category. Use the existing bundle ID `local.pantryplan.PantryPlan` for the app record. Keep its storage keys, iCloud container and backup formats so installs can update in place. The public version includes the privacy policy under **Help and more** and requires a release version of Xcode supported for App Store submissions. Local builds 1.0 (1) and 1.0 (2) were signed as Pantry Plan. [Apple submission requirements](https://developer.apple.com/app-store/submitting/)

**Subtitle**

Meal Planner & Grocery List

**Listing description**

Plan a week of dinners and get one grocery list. Find ideas for your household or browse 67 dinners, preview the recipe, and pick what to make. Use the food you have and buy the rest in whole packages. In the store, check items off by aisle. If groceries are missing after pickup, see what you can make with what came home. Cook with one step at a time and use your Apple Watch to check the grocery list.

Budget estimates use example prices. You can record what you actually paid. The core planner works without an account.

**Review notes**

The app opens to a sample week. Tap **Find dinners for me** in Plan, try “under 20 minutes,” then add a dinner. Tap **Use this week** to see Shop and check a grocery off. In Cook, pick a dinner and advance through the steps. Core features work without signing in or entering a payment method. In Shop, the Walmart option is a deliberate handoff and checkout happens with Walmart. iCloud list sharing and a Mac connection for Claude Haiku are optional. In Plan, open **Help and more → Privacy policy** to see the app’s data practices. The Watch checklist uses the paired iPhone’s list.

**Media and support**

- The Easy Dinners screenshots are bundled in `ios/build/AppStoreSubmission/EasyDinners/Easy-Dinners-App-Store-Screenshots.zip`. The six iPhone screenshots are 1320 × 2868 and the Watch screenshot is 416 × 496. They show simulator examples. [Apple screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/)
- The support page needs a verified public contact. Useful topics include sample versus recorded prices, shopping checklist recovery, backups, photo removal and disconnecting optional services. Use **Help and more** as the starting point in the app.
- Publish the privacy policy at a public URL before entering it in App Store Connect. Use the data practices in the in-app policy, identify the publisher and privacy contact, and confirm the policy’s retention and deletion statements for any hosted support or connected gateway. [Apple privacy requirements](https://developer.apple.com/help/app-store-connect/manage-app-information/manage-app-privacy/)
- Easy Dinners 1.0 (3) was archived and signed with the installed Xcode beta. Its local export is in `ios/build/AppStoreSubmission/EasyDinners/Distribution/`. App Store Connect authenticated on retry and rejected the exact listing name **Easy Dinners** as already in use. The app record and upload are pending a listing name Apple accepts.

## November 26 rollout handoff

- **Internal install.** The fixed household pilot is `pantry-plan-pilot-2026-11-26`, version 1.0 (1). Its signed package is in `ios/build/PilotRollout/PilotDistribution/`. Xcode’s archive validation found no App Store Connect record for `local.pantryplan.PantryPlan`. The record needs to be created before Apple can validate or process the upload. Use the signed development archive for registered-device testing.
- **External beta.** Prepare one TestFlight group for 10–20 households. Fill in beta test information, a support contact, and review details in App Store Connect. Ask testers to use Plan, Shop and Cook for two ordinary weeks, try a missing grocery, and share feedback. Review crashes and the first points where people stop before expanding the group. [Apple TestFlight](https://developer.apple.com/testflight/)
- **Build 1 beta test notes.** Start with **Find dinners for me**. Pick a week, try a swap, and use Shop to check items off. After a grocery run, try making a dinner with what you brought home. Prices labeled **example prices** are illustrative.
- **Comparison build test notes.** Look for **Browse all** in Plan, preview a dinner and assign it a day. In Shop, try recording a different-size pack of the same grocery. If you want, enable **Track my pilot progress** under **Help and more** and share the summary after two weeks. Keep tester feedback tied to the build number.
- **Privacy review.** Review the exact release build for local recipe photos, receipt text recognition, optional local pilot counts with manual sharing, optional household list sharing through iCloud, optional Haiku requests and the retailer handoff. Document what each enabled path sends and to whom before completing the privacy details. Set the support and privacy URLs after choosing their public destination. [Apple App Privacy Details](https://developer.apple.com/app-store/app-privacy-details/)
- **Launch copy.** *Plan dinners around your household and the food you have. Browse a photo-backed catalog, swap a dinner, and get one shopping list with whole package counts. After pickup, see what you can still cook with what came home.* Lead with screenshots of the Finder, package checklist, and a missing-grocery recovery. Keep photo credits and example-price labels visible.
- **One audience.** Start with people who already plan and shop for three or more dinners a week. Share the app through one audience we can talk with directly. Use the beta notes and support workload to decide when the public launch is ready.

November 19, 2026. Everything here is prepared for Noah to act on. Nothing has been signed up for, applied to, posted or sent. Facts from third-party sites are marked; check the official page before relying on them.

## 1. Real prices: three routes

| Route | What it gives | What it costs Noah | Notes |
|---|---|---|---|
| **Kroger public API** (developer.kroger.com) | Product search with prices for a chosen store, store locations, and adding items to a shopper's Kroger cart after they sign in. No checkout: the shopper pays in Kroger's app. | Register a developer app; keys must live on a server, not the phone | Third-party summaries mention about 10,000 product calls a day; check the official limits and terms. Covers Kroger-family stores only. |
| **Instacart Developer Platform** (docs.instacart.com) | A "shopping list" or "recipe page" link: the shopper picks a nearby store on Instacart, items are matched, and they check out there. Affiliate commission on the whole cart (per Instacart's Canadian FAQ; confirm the US terms). | Apply for the Public API; the in-app Partner API needs individual approval | Covers many stores at once, Walmart excepted. Prices are Instacart's, which can differ from in-store prices. |
| **Walmart affiliate (Impact)** | Commission on purchases after a tracked link. The existing add-to-cart link could carry tracking. | Apply through Walmart's affiliate program on Impact | Third-party guides say grocery pays about 1–3% with a short cookie window; confirm on the live program. No price data. |

**Recommendation:** start with **Instacart** for the widest reach with no store integration work (one link per week's list), and **Kroger** for real per-store prices where Kroger stores exist. Keep the Walmart link and add affiliate tracking once approved. Every source must stay labeled with its store and date, and the example prices stay apart, as the product rules require.

## 2. TestFlight with 10–20 households

Apple allows up to 10,000 external testers per app; the first build of each version goes through Beta App Review, and a beta description and review contact must be filled in. Noah does the App Store Connect steps (App Store submission is not authorized for Claude).

**What to say to testers**
> Thanks for trying Pantry Plan. It plans five dinners for your household and makes the grocery list, counting whole packages. Prices are examples for now, so the real total is whatever your store charges. Use it for two weeks the way you normally shop. Then I'll ask you five quick questions.

**Five questions after two weeks**
1. Did you shop from the list? Which weeks, and why not on the others?
2. Which dinner did you swap first, and what did you want instead?
3. Did you add one of your own dinners? What stopped you if not?
4. What was confusing or felt like too much?
5. Would you miss it if it disappeared tomorrow?

The app's "Your weeks" count (Saved weeks and help) shows planned and shopped weeks on each tester's phone, so testers can read it back to you.

## 3. App Store page (draft)

- **Name:** Easy Dinners
- **Subtitle:** Meal Planner & Grocery List
- **Keywords (100 characters):** meal planner,grocery list,budget,family dinner,weekly,shopping,pantry,recipes,leftovers,cheap
- **Description draft:**
  > Pantry Plan picks five dinners for your household and turns them into one grocery list, counted in whole packages, so you buy what you need and see what will be left over. Swap any dinner, add your own family favorites, and check things off as you shop. Cook mode shows one step at a time in big letters.
  > Example prices give you a starting estimate. You can record your own prices from a receipt. Use the core planner without signing in. Sharing a list through iCloud or using an optional connected service sends the data needed for that action.
- **Screenshots, in order:** the ready week ("Your week is ready"), Plan with the cost card, Shop with the aisle list, Swap with "Uses up the leftover…", Cook step card, Your dinners editor. Use the captures in captures/week-rhythm/ as the starting layout. The `aso-appstore-screenshots` skill can generate them when the page is set up.
- **Avoid:** savings claims, "healthy", nutrition, "real prices" before a real source exists.

## 4. Community partners (draft one-pager)

**Pantry Plan: a free dinner planner for households on a tight budget**
- Plans dinners for 1–8 people and builds the grocery list in whole store packages, after what's already at home.
- Shows what will be left over and suggests dinners that use it up.
- Households can add the dinners they already make; nothing is invented.
- Works without an account. Data stays on the phone.
- What we're asking: share it with 10–20 households who'd try it for two weeks and tell us what's confusing.
- What we don't claim: nutrition advice, guaranteed savings, or store prices (prices are examples until a household records its own).

**Email draft (Noah sends, if at all)**
> Subject: A free dinner-planning app for families you work with
> Hi [name], I'm building Pantry Plan, a free iPhone app that plans a week of dinners and a grocery list in whole packages, for households watching their grocery budget. I'm looking for 10–20 families to try it for two weeks and tell me what's confusing. There's no account and nothing to buy. Would you be open to sharing it? I can send a one-page summary.

Possible partners: SNAP-Ed and county extension nutrition programs, school family-resource centers, food bank client programs, parenting groups. Keep any outreach free of health or savings claims.

## 5. Business model

- **Free:** planning, shopping list, cook mode, your own dinners, receipt prices.
- **Revenue:** store referral commissions (Instacart, Walmart affiliate, possibly Kroger) once approved. These don't change what the shopper pays.
- **Later, optional:** a small yearly plan for AI meal requests if hosted AI costs need covering, priced low, and only after testers say they'd miss the app.
- **No ads, no data selling.** The honest-prices promise is the brand.

## 6. Content (only after real prices exist)

Weekly post idea: "5 dinners for a family of 4 this week, [real total] at [store], [date]." The total must come from a real, dated source (Kroger or Instacart prices, or a real receipt). **Don't publish the app's example prices as real.** Three formats: a 30-second screen recording of planning a week; a "what was left over and how we used it" post; a "one family's own dinner" feature, with permission.

## 7. Share links

When the App Store page exists, the "Share this week" text can end with "Planned with Pantry Plan: [App Store link]". Until then it says "From Pantry Plan" with no link.

## Sources

- Kroger API (third-party summaries): [Jentic](https://jentic.com/apis/kroger.com/kroger), [kroger-api on PyPI](https://pypi.org/project/kroger-api/)
- Instacart: [Developer Platform](https://company.instacart.com/business/developers), [API docs](https://docs.instacart.com/developer_platform_api), [Grocery Dive](https://grocerydive.com/news/instacart-new-api-program-recipes-ge-appliances-nyt-cooking/711418), [affiliate FAQ (Canada)](https://company.instacart.ca/affiliate)
- Walmart affiliate: [terms](https://affiliates.walmart.com/terms), [FAQ](https://affiliates.walmart.com/faqs), [third-party guide](https://authorityhacker.com/walmart-affiliate-program/)
- TestFlight: [Apple TestFlight](https://developer.apple.com/testflight/), [Invite external testers](https://www.developer.apple.com/help/app-store-connect/test-a-beta-version/invite-external-testers)
