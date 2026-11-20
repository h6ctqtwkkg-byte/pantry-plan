# Grocery flows research for Pantry Plan

Research completed November 4, 2026. Purpose: identify documented patterns from Walmart, Instacart, Kroger, Target, Mealime and AnyList, then translate them into a practical Pantry Plan flow. This is research and a proposed product direction, not implementation or retailer-access approval.

## Recommendation

Keep Pantry Plan centered on deciding what to cook and what the household actually needs to buy. Use familiar grocery patterns for finding items, reviewing quantities, handling unavailable products and returning to previous orders. Preserve the Summer Fruit Table identity and existing native navigation.

The proposed journey is:

**Set a dinner goal → review dinners → review pantry quantities → review the shopping list → choose/confirm store context → resolve product matches → continue to retailer checkout → show confirmed retailer orders.**

Store selection can happen earlier when the shopper wants live prices. It must happen before any estimate is described as specific to that store. A person using sample or recorded prices should still be able to plan and make a usable list without a retailer login.

These recommendations are design hypotheses based on documented behavior and Pantry Plan's existing mechanism. They are not demonstrated conversion improvements or proof of product demand.

## Evidence and limits

- Read official help, product and developer material. Important current material includes Walmart's October 30, 2026 Sparky announcement and Instacart's developer introduction updated October 30, 2026.
- Company product announcements establish advertised capabilities, not independent measures of effectiveness. No company-reported growth, savings or conversion metric is used to rank the apps.
- No competitor account was created, logged-in checkout performed, payment made, private order history accessed, or native competitor app installed/tested. Exact current screen positions and personalized variants remain unverified. Published screenshot descriptions are supporting context, not a native usability test.
- Mealime's support guide describes a useful planning-to-shopping sequence but is older material; this does not verify that every named delivery integration still works today.
- Existing Pantry Plan code and prior native evidence were reviewed. BUILD-005's new Orders/disclosure screens remain visually unverified because the owner prohibits simulator use. No simulator or development server was started for this research.
- A feature visible in another company's app is not evidence its API or partnership is available to Pantry Plan.

## Six documented approaches

| Product | Documented journey | Pattern worth adapting | Important boundary |
| --- | --- | --- | --- |
| Walmart | Choose fulfillment/location, reserve a slot, build the cart, review fulfillment groups, then check out. Its public guide distinguishes store fulfillment from shipped items. [Site/app guide](https://www.walmart.com/help/article/the-walmart-site-and-app-experience/27f2678cb25a40a7b57a359fec3ca67f) | Keep shopping context visible and make split fulfillment apparent. | A generic store name is insufficient evidence of location-specific prices or availability. |
| Instacart | Search or browse, add/adjust products, review cart and replacement instructions, confirm fulfillment/payment details, then explicitly place the order. Its help permits building a cart before signup. [Ordering guide](https://www.instacart.com/help/section/odpar8/360039163432) | Give value before asking for an account; make cart review a clear checkpoint. | For delivery, Instacart may choose the physical location; pickup supports shopper location choice. Do not assume a retailer name always means an exact branch. |
| Kroger | Confirm the shopping method/store, shop, then select a pickup window during checkout. It distinguishes its estimated checkout amount from the eventual charge. [Pickup FAQ](https://www.kroger.com/hc/help/faqs/ways-to-shop/pickup) | Show persistent store/method context and distinguish estimated from final amounts. | Store rules, slot timing, substitutions and actual weights can change the result. |
| Target | Fulfillment eligibility appears with products; shoppers can provide item-specific alternatives and broader substitution preferences. [Pickup/substitution help](https://www.target.com/help/articles/delivery-options/drive-up-order-pickup) | Put replacement choices near the affected item, with a clear no-replacement option. | Target's choices and remembered preferences are its capabilities, not automatic rights for our app. |
| Mealime | Choose automatic planning or select recipes, inspect the plan, generate a combined grocery list, shop, then use recipe cooking information. Its guide connects ingredients back to the recipes using them. [Getting-started guide](https://support.mealime.com/article/151-getting-started-guide) | Preserve the connection between dinner decisions and the shopping list. | Its documented recipe/content and integrations are not available to us merely because we study the flow. |
| AnyList | Build categorized lists, reuse frequent items, share lists, and optionally connect recipes to a meal calendar or unscheduled queue. [Lists](https://www.anylist.com/lists), [meal planning](https://www.anylist.com/meal-planning), [queue](https://help.anylist.com/articles/meal-plan-queue/) | Make repeat shopping and household coordination efficient; do not force dates before someone has chosen meals. | Recent checklist activity is not proof of a retailer order. The owner explicitly wants real store orders in Orders. |

## Findings that change our product decisions

### 1. Planning should work before store authentication

Instacart's ordering guide documents delaying account creation until checkout. That supports testing a similar progressive commitment in Pantry Plan, rather than leading with account setup. This is a proposed application of the pattern, not a measured result for our audience. [Ordering guide](https://www.instacart.com/help/section/odpar8/360039163432)

For us: start with household size, dinner count and a clearly scoped dinner budget. Pantry entry is optional. Ask for a retailer account only when a supported capability actually requires it. Do not put the founder's unavailable affiliate signup in the shopper's normal onboarding.

### 2. Location and fulfillment are price dependencies

Instacart documents cart removals after a store/address change or loss of availability. Walmart's guide also describes fulfillment groups rather than one universal delivery method. [Instacart order changes](https://www.instacart.com/help/section/2114054412), [Walmart guide](https://www.walmart.com/help/article/the-walmart-site-and-app-experience/27f2678cb25a40a7b57a359fec3ca67f)

For us: changing store context invalidates associated product matches and quotes. Show which dinner ingredients need attention. Never silently remove dinner requirements merely because a product disappeared. Keep single-retailer purchasing as the first integration target; multiple retailers introduce separate carts and fulfillment concerns.

### 3. Keep four different money concepts separate

Walmart explains that a temporary card authorization can differ from the final charge. Instacart explains that its final total can change with replacements, actual weights, removals or additions. [Walmart holds](https://www.walmart.com/help/article/temporary-holds-and-charges/e5dcfc1ca83e49d4999fb510c7fe13af), [Instacart holds](https://www.instacart.com/help/section/x67wx4pbe/360039572571)

Our product should distinguish:

1. Dinner-ingredient estimate from our package math.
2. Retailer cart amount after matching and retailer review.
3. Temporary authorization, only if a supported source actually supplies it.
4. Final store-reported order total.

Do not label these all as a single total. Unknown taxes, delivery charges, tips, deposits, discounts and bag fees stay unknown. Do not fill them with invented constants or present a partial subtotal as the checkout total. Instacart also notes retailer-controlled pricing can differ across channels; a platform price is not automatically the shelf price. [Instacart pricing terms](https://www.instacart.com/terms)

### 4. Ingredient needs and purchase packages belong together

Mealime's guide describes consolidated quantities and ingredient details that explain recipe usage. That is especially relevant to a package-aware dinner planner. [Mealime guide](https://support.mealime.com/article/151-getting-started-guide)

For us: a rice row should explain the dinner requirement, quantity already owned, quantity still needed, package to purchase and source/date of its price. These are related values, not interchangeable quantities. Keep this detail on demand so the checklist stays readable in an aisle. The engine already provides most of these numbers; the missing work is presentation and route clarity.

### 5. A usable list includes organization and everyday additions

Mealime's grocery-list documentation uses store-style categories and a pre-shopping check of kitchen stock. AnyList documents categorized lists, item notes and reusable frequent items. [Mealime grocery list](https://support.mealime.com/article/75-how-the-grocery-list-works), [AnyList lists](https://www.anylist.com/lists)

For us: group items by department and show remaining items clearly. Later add ordinary groceries such as breakfast items through an explicit extras area. Those extras must not be silently excluded from a displayed whole-cart total. The current dinner budget should remain clearly scoped; a future broader grocery budget needs its own explicit product decision.

We should not copy a simple crossed-off pantry check as if it recorded an exact stock quantity. Our engine needs real amounts; a quick pantry review must retain that distinction.

### 6. There are three different kinds of substitution

Walmart documents accepting/refusing replacements and charging the replacement item's price. Target documents item-specific preferred alternatives and broader substitution settings. [Walmart substitutions](https://www.walmart.com/help/article/substitutions-for-store-pickup-and-delivery-items/c8dd3973509b42488da66a362af4666d), [Target substitutions](https://www.target.com/help/articles/delivery-options/drive-up-order-pickup)

Our labels should distinguish changing a dinner, choosing a different package/product before checkout, and responding to a retailer's out-of-stock replacement after ordering. Recheck quantities and the budget after a product change. Only show retailer-level replacement controls when an approved API can transmit them. An ingredient exclusion is not an allergen-safety assurance.

### 7. Repeat shopping still needs a fresh review

Walmart's repeat-purchase flow returns old items to a cart for quantity adjustments. Kroger exposes personalized recent-purchase suggestions. [Walmart reorder help](https://www.walmart.com/help/article/reorder/8c2a6854a3e9428faa93836347c46dd2), [Kroger recent purchases](https://www.kroger.com/products/my-recent-purchases)

For us: repeating a saved dinner plan should reuse meal choices, then apply current household, pantry and price inputs. Repeating a real order should create a new reviewable shopping draft only when supported. Neither action should directly place an order or treat historical prices as fresh quotes. A saved plan and a retailer purchase remain separate objects.

### 8. Order history is a recovery surface

Target documents status/tracking in order details and receipt access through purchase history. [Target tracking](https://www.target.com/help/articles/orders-purchases/track-order), [Target receipts](https://www.target.com/help/articles/orders-purchases/print-a-receipt)

For us: the eventual latest order should lead to real items, source-reported amounts, available fulfillment status and the retailer's own support/receipt tools. Cancellation, refunds or tracking controls require real provider support. Opening a shopping link is only a handoff; it is never an order confirmation. The current unconnected Orders screen is the truthful state until access exists.

### 9. Shared households benefit from a shared source of truth

AnyList documents shared recipes and meal planning where edits propagate to trusted household members. [Household sharing](https://help.anylist.com/articles/share-recipes-meal-plan/)

For us: eventual household sync needs clear membership and conflict handling. A first local release can offer an explicit share/export action without pretending it is real-time collaboration. Order-history sharing should require a separate decision; inviting a household member must not silently expose private purchase records.

### 10. AI cart creation is already in the category

Walmart's October 30 announcement describes meal/occasion planning and list-image input. Instacart's June 18 announcement describes a conversational cart assistant informed by its own preferences and history, with explicit consumer review. These are company descriptions, not independent performance findings. [Walmart announcement](https://corporate.walmart.com/news/2026/10/sparky-shopping-assistant-expansion), [Instacart announcement](https://company.instacart.com/updates/instacarts-ai-assistant-powered-by-14-years-of-grocery-expertise)

For us: use AI to reduce preference-entry effort and propose editable meal candidates. Keep package quantities, pantry accounting and budget calculations in code. Do not pitch AI meal generation plus a cart as an unoccupied category. A stronger hypothesis to test is whether people value a clearly explained, pantry-aware dinner budget enough to return weekly.

## What the public integrations actually establish

| Route | Verified evidence | What remains unproven for Pantry Plan |
| --- | --- | --- |
| Walmart | Existing project research documents an OPD partner path; public shopping and account flows are documented. | Approved credentials, commercial-use terms for our exact use, store/product coverage, actual cart behavior and customer purchase-history access. See WALMART-FEASIBILITY.md and ORDER-HISTORY-ACCESS.md. |
| Instacart Developer Platform | Its concrete shopping-list guide returns a hosted list URL; the shopper reviews store/products and continues checkout. [Shopping-list flow](https://docs.instacart.com/developer_platform_api/guide/concepts/shopping_list) | Native quote retrieval, exact package matching, order callbacks and customer history must not be inferred from the hosted list. |
| Instacart product-link endpoint | Current reference supports measurements and optional identifiers; legacy top-level quantity/unit are deprecated in favor of measurement entries. [Endpoint reference](https://docs.instacart.com/developer_platform_api/api/products/create_shopping_list_page) | The FAQ still differs on some identifier/merchant capabilities and warns quantity matching is not guaranteed. Validate the permitted configuration with the provider. [FAQ](https://docs.instacart.com/developer_platform_api/faq) |
| Instacart broad introduction | Advertises pricing/inventory-aware experiences and in-app checkout. [Introduction](https://docs.instacart.com/developer_platform_api/) | Broad capabilities are not proof that the specific endpoint granted to us returns raw prices, exposes native checkout or imports existing orders. Earlier blanket wording that every Instacart flow is link-only is also too broad. Resolve endpoint and entitlement scope explicitly. |
| Instacart Connect | Has fulfillment/post-checkout capabilities but is documented for retailer partners. [Connect introduction](https://docs.instacart.com/connect) | It is not automatically a consumer app's way to retrieve a shopper's existing Instacart history. |
| Kroger / Target | Public consumer flows supply useful UX evidence. | Developer/commercial rights and the precise quote/cart/history endpoints for our app were not established in this pass. No credentials or live tests exist. |

Walmart affiliate eligibility requires legal majority, and Instacart's developer partner criteria require 18+. Changing the screen flow does not resolve those account requirements. No signup workaround is proposed. [Walmart terms](https://affiliates.walmart.com/terms), [Instacart partner FAQ](https://company.instacart.com/business/developers)

## Incorporation priorities

| Priority | Work | Why it belongs here | Access dependency |
| --- | --- | --- | --- |
| First | Short first-run dinner setup; clearer main action into shopping review | Make the existing engine approachable before more features | None |
| First | Meal detail and ingredient-to-dinner explanations | Shoppers need to understand what they will cook and why they are buying each item | A usable cooking view needs vetted, permitted content; current samples lack steps |
| First | Department-grouped checklist and explicit share/copy list | Improve the actual grocery trip and provide a useful handoff independent of API approval | No retailer API for local grouping/share; recipient use remains under its own terms |
| Next | Reuse a saved plan with fresh pantry/pricing, meal favorites and explicit item notes | Reduce work on the second and third week | Local data work and appropriate regression checks |
| After access | Exact store/fulfillment context, reviewed product matches and replacements | Make estimates and retailer handoff credible | Approved APIs, permitted use, location data and quantity proof |
| After access | Actual orders, supported status/receipt links and carefully reviewed reorder | Complete the retailer lifecycle | Shopper-authorized history/order integration |
| Later | Shared household state, calendar scheduling and richer personal preferences | Support repeat usage after the basic journey works | Authentication, sync/privacy and user testing |

Do not add a huge product-discovery home page, loyalty-advertising surfaces, speculative nutritional badges, simulated checkout, or unsupported live tracking as the next design pass. These expand scope without resolving our current meal/list/content gaps.

## Remaining validation

The next step is a small task-based trial with solo shoppers, couples and families using the proposed screen plan in FLOW-006.md. Measure whether people understand the budget scope, pantry quantities, substitutions, price source and handoff boundary. We have not measured those outcomes, willingness to pay or retention. Record exact API inconsistencies as partner questions before committing to a native checkout architecture.
