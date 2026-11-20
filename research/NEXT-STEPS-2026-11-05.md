# Pantry Plan: what to do next

November 5, 2026. A review of the current app plus outside research, by Claude Code. Read-only: no build, simulator, server, account signup or paid call.

## Bottom line

The planning engine and the iPhone interface are in good shape. More screens won't get Pantry Plan to paying users. Three other things will: enough recipes to use for more than a week, prices that are real, and real households using it on their own phones. Do them in that order, and freeze visual redesign until testers ask for changes.

The most important research finding is that **Kroger's free public API returns per-store regular and sale prices and can add items to a signed-in shopper's Kroger cart**. Walmart's access still depends on a discretionary review that hasn't started. Instacart's developer platform says it isn't accepting new applications. If testers shop at Kroger-family stores, Kroger is the fastest route to real prices.

## Where the app stands

**What's strong**

- The engine combines dinners, subtracts pantry once, buys whole packages and works in integer cents. 91 host Swift tests pass with 1 skipped, and 214 Node tests pass.
- The full loop exists: plan, pantry, a department-grouped list with share, save, reuse with today's inputs, and recorded prices in g, oz or lb.
- The honesty rules are built in. Unknown prices never count as free, and incomplete totals say so.
- AI suggestions are optional and validated, and the model never supplies prices.

**What blocks real use**

| Gap | Evidence | Why it matters |
| --- | --- | --- |
| Recipes | 7 sample dinners and 18 ingredients. 3 dinners have cooking steps, and all are unvalidated. | A family planning 5 dinners a week sees every recipe within two weeks, while competitors offer thousands. This is the most likely reason a tester would stop. |
| Prices | Demo prices are fictional. Real prices come only from typing each one in. | The product promises "fits your budget", and fictional totals can't keep that promise. Typing 12–18 prices a week is the friction WALMART-FEASIBILITY.md already flagged. |
| No real household has used it | No TestFlight build, never installed on a physical phone, and the bundle ID is still `local.pantryplan.PantryPlan`. | Every product decision so far is still a hypothesis. |
| AI works only on the Mac | The app accepts only a localhost gateway, and the gateway refuses to run publicly without per-user sign-in. | Acceptable for a first beta, but testers can't use AI yet. |
| Orders screen has nothing behind it | Orders opens from Shop and Saved, but no provider exists. | Testers would find two entry points to an empty state. |
| App Store paperwork | There's no privacy manifest, although AppModel uses UserDefaults, an API Apple requires a stated reason for. There's also no privacy policy. | Both are needed before external TestFlight or App Store submission. |

**Process note:** The project went through three visual directions in two days and now has about 30 status documents. The app looks good enough to test, and more time on its look has stopped paying off.

## Research findings

### Store prices: the access picture has changed

| Route | What I verified on Nov 5 | Limits |
| --- | --- | --- |
| **Kroger Public API** | Free registration gives a client ID and secret. The [Products API](https://developer.kroger.com/api-products/api/product-api-public) returns the regular and promo price for a given store (`locationId`), a national price, aisle and stock level. It allows 10,000 calls a day. The [Cart API](https://developer.kroger.com/api-products/api/cart-api-public) adds items to a signed-in shopper's cart (OAuth authorization code) and allows 5,000 calls a day. Checkout stays in Kroger's own app. | The [terms](https://developer.kroger.com/terms), dated April 2019, forbid building a database of results or caching longer than the cache header allows. They forbid putting credentials in open source and implying Kroger's endorsement. You must be of legal age to sign a contract, and Kroger can end access at any time. I found no ban on paid apps, but no explicit permission either; ask APISupport@kroger.com. |
| **Walmart OPD** | Unchanged from WALMART-FEASIBILITY.md: an Impact affiliate account first, then a discretionary private-partnership review. Not started, because the school network blocks it. | Discretionary, with no guaranteed reply. |
| **Instacart Developer Platform** | The [official page](https://company.instacart.com/business/developers) says "We are currently not accepting new applications" and has no waitlist. Applicants must be 18+ and in the US or Canada. | The hosted shopping-list handoff discussed in FLOW-006's research isn't open to new apps right now. |

Because of Kroger's terms, live prices would have to be fetched on demand through a server you run, not stored. The AI gateway needs the same kind of server, so one hosted backend with sign-in would unlock both.

Kroger also runs regional chains such as Ralphs, Fred Meyer, King Soopers and Harris Teeter. Ask testers where they shop before building this.

### A no-approval upgrade for demo prices

[BLS Average Price Data](https://www.bls.gov/cpi/additional-resources/average-price-publication-list.htm) publishes monthly US city-average prices for staples such as long-grain rice per lb, eggs per dozen and chicken per lb. It's public government data that needs no signup. Replacing the fictional demo prices with "US average, BLS, [month]" would make the default estimate realistic and keep it honest, because it's a national average, not a store price. Coverage is partial, so items with no series stay unknown, which matches the existing rule.

### Recipes: what you can legally use

- **Copyright:** The US Copyright Office says copyright doesn't protect a [mere listing of ingredients](https://webharvest.gov/peth04/20041015023438/http://www.copyright.gov/fls/fl122.html), but written directions and descriptions can be protected. You can build dinners from common ingredient combinations but should write your own steps.
- **USDA MyPlate Kitchen:** It offers government recipes aimed at budget cooking. USDA asks for attribution, and some recipes come from partner organizations, so check each one's source. The site couldn't be reached from here, so this needs verifying.
- **Real work:** The engine needs every new ingredient mapped to a package size and unit. Growing to about 30–40 dinners means 60–80 ingredients. AI can draft the mappings, but a person has to check them.

### Market and pricing

- **Crowded niche:** The AI budget meal planner category filled up in 2026, with Budget Bites, Kitchen Crew, Plate Planner and MealPlannerAI on the App Store, most with few ratings. Walmart (Sparky) and Instacart have their own AI cart assistants. Pantry Plan's difference has to be trustworthy pantry-aware package math and real prices, not "AI plans your meals".
- **Price anchors:** [Mealime Pro costs $2.99 a month](https://apps.apple.com/US/app/id1079999103) on the App Store. [Plan to Eat costs $49 a year or $5.95 a month](https://learn.plantoeat.com/help/how-much-does-plan-to-eat-cost). Third-party figures for other apps conflict.
- **Conversion:** [RevenueCat's 2026 report](https://www.revenuecat.com/state-of-subscription-apps-2026/), as summarized secondhand, says hard paywalls convert trials to paid at about 10.7% by day 35, against 2.1% for freemium. In Health & Fitness, 60.6% of subscriptions are annual. Food apps aren't broken out separately.
- **Cost alignment:** Live prices and AI cost money per use, while planning with recorded prices costs nothing. That gives a natural line between free and paid.

### Launch requirements

- **Apple Developer Program:** $99 a year, and the holder must be old enough to sign a contract. Kroger, the Walmart affiliate program and Instacart have the same rule. If that isn't the owner yet, a parent or guardian, or a business they control, would hold the accounts.
- **Before external testing:** a real bundle ID, a privacy manifest, a privacy policy URL and App Privacy labels.
- **AI consent:** Since November 2025, [guideline 5.1.2(i)](https://techcrunch.com/2025/11/13/apples-new-app-review-guidelines-clamp-down-on-apps-sharing-personal-data-with-third-party-ai) requires explicit permission before personal data goes to a third-party AI. A line in the privacy policy isn't enough, and [developers report rejections](https://developer.apple.com/forums/thread/820209) when reviewers didn't see the consent step. The current "Pantry shared with AI" disclosure is a start, but it will need to become an explicit permission step once AI ships.
- **TestFlight:** Internal testers (up to 100, App Store Connect team members) need no review. External testers need a one-time Beta App Review.

## Recommended plan

### Next two weeks: get it into real hands

1. **Recipe sprint:** Go from 7 to about 30 budget dinners and about 60 ingredients with package sizes, with your own written steps for each. Cook a few of them for real.
2. **Real reference prices:** Replace the fictional demo prices with BLS US averages, labeled with the month.
3. **Beta prep:** Set a real bundle ID, add a privacy manifest and a short privacy policy, hide Orders until a provider exists, and ship with AI off.
4. **TestFlight:** Give the app to 5–10 households, a mix of single people, couples and families, and ask where they shop.

Measure four things:

- Did they plan a second week without a reminder?
- Did the list match what they actually bought?
- How far was the estimate from the receipt?
- Which prices did they bother to enter?

### Weeks 3–6: make prices real

5. If testers shop at Kroger-family stores, register for Kroger's public API. Build a small hosted backend with sign-in that matches ingredients to products at the shopper's store and can send the list to their Kroger cart. Fetch prices fresh each time, as the terms require.
6. Host the AI gateway on the same backend, behind an explicit AI consent screen.
7. Keep the Walmart application as a parallel long shot for when a network allows it.

### After testers keep coming back: charge

8. Keep planning, pantry, the list and recorded prices free. Charge for live store prices, add-to-cart, AI suggestions and the larger recipe library. Test prices around $3–5 a month or $30–50 a year. Don't charge until testers come back on their own.

### Pause

- More visual identity work.
- Order history. None of the retailers researched offers an access path for it.
- The web version, which is behind the native app. Keep it up only if testers use Android.
- New documentation layers. One short record per milestone is enough.

## Decisions only the owner can make

1. Whether to enroll in the Apple Developer Program ($99 a year), which is required for TestFlight.
2. Where recipes come from: written in-house with AI drafting, adapted from USDA, or from a licensed recipe API (not priced in this pass).
3. Which store gets live prices first: Kroger now, since it's self-serve, or wait for Walmart.

## What this pass did not verify

- Whether Kroger explicitly permits its public API in a paid app. The terms don't forbid it; confirm with Kroger.
- MyPlate Kitchen's recipe count and per-recipe terms, because the site was unreachable.
- Competitor prices other than Mealime and Plan to Eat.
- RevenueCat's figures, which came from secondary summaries, not the full report.
- Licensed recipe API pricing.
