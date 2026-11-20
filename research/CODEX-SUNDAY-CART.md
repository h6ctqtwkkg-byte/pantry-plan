# Pantry Plan on Sunday

## The product I would build

On Sunday, someone opens Pantry Plan with a number in mind and a store they already use. Give them **one week of dinners they can edit, priced as one purchase at that store**. They can keep two dinners, replace the third, and see exactly what changes at checkout. The part worth testing is whether they trust that first proposal enough to put it in the cart and come back next Sunday.

The first customer I would recruit already orders groceries for pickup, buys for two, and chooses about three dinners before the week's shop. They already know how to shop at their store. Success means they can stop searching for recipes, converting servings to packages, and looking up each product themselves. Bentonville and Walmart are a practical first target. Household size, dinner count and retailer should be editable.

Two complete menus would give a shopper more choice up front, but someone who likes two meals in each would still have to assemble a week. I would lead with one menu and a **Swap dinner** action that keeps the other two. Offer another whole week if the entire proposal misses. At the next visit, give them the option to keep a favorite and choose the other meals around it.

## What $40 buys in the prototype

This is a worked design example for Walmart pickup in Bentonville. **All prices and packages below are invented for the exercise.** The $40 is for dinner groceries added on this trip, before tax and fulfillment fees. The shopper has enough rice and oil. No other pantry ingredients, coupons, membership offers or existing-cart items are assumed. Listed seasonings cover the meals.

| Dinner for two | What the cook uses |
| --- | --- |
| Lime salmon and broccoli rice bowls | The 12 oz salmon pack, broccoli, one lime, some salsa, rice and oil |
| Chicken fajitas with black beans | 12 oz chicken, two peppers, four tortillas, one can of beans, one lime, seasoning, some salsa and oil |
| Pepper, bean and cheddar quesadillas | One pepper, four tortillas, one can of beans, cheddar, remaining salsa and oil |

| Store package | Buy | Illustrative cost |
| --- | ---: | ---: |
| Frozen salmon fillets, 12 oz | 1 | $10.80 |
| Chicken strips, fixed 1 lb pack | 1 | $5.60 |
| Bell peppers, 3 count | 1 | $3.90 |
| Frozen broccoli, 12 oz | 1 | $1.80 |
| Flour tortillas, 10 count | 1 | $2.50 |
| Shredded cheddar, 8 oz | 1 | $2.70 |
| Black beans, 15 oz | 2 × $1.15 | $2.30 |
| Salsa, 16 oz | 1 | $2.65 |
| Limes, each | 2 × $0.55 | $1.10 |
| Fajita seasoning, one packet | 1 | $0.90 |
| **Dinner additions** | **10 product lines** | **$34.25** |

**Swap salmon for chicken and broccoli rice bowls.** The new dinner uses 12 oz chicken. With the fajitas, that makes 24 oz, so the shopper needs two 16 oz chicken packs. Remove the $10.80 salmon and add one more $5.60 chicken pack. **The revised week costs $29.05, saving $5.20.** All other lines stay the same. Show that sentence beside the swap, before the shopper accepts it. A shopper who likes salmon can keep it and still come in $5.75 under the example budget.

**What the photo changes.** Suppose last week's grocery photo suggests rice. Ask whether there's enough for the bowl dinner. With rice confirmed, proposing a bowl avoids opening another package. A third tortilla dinner using four tortillas would bring the week to 12, requiring a second 10-count pack. If rice is gone, compare the cost of buying rice against the extra tortillas when choosing the dinner. A shopper can skip the photo entirely.

**What a price change looks like.** If salmon rises to $17.40 before the handoff, the original week becomes $40.85. Offer the $29.05 chicken week or let the shopper explicitly accept the $0.85 overage. If the salmon price is missing, display “$23.45 priced so far · salmon still needs a price” and offer the fully priced swap. If the shopper has $25 and $29.05 is the cheapest complete plan among the menus actually checked, show the $4.05 gap and offer to search a different set of meals or change the dinner count. Never silently drop a serving or call an incomplete basket affordable.

## Four iPhone screens

| Screen | What earns its place | Main action |
| --- | --- | --- |
| **Plan this week** | Show the saved household and pickup location. Ask “How much for dinners this week?” with the dinner count beside it. Offer photo or receipt review as a shortcut. | **Find my dinners** |
| **Your dinners** | Show the three meal names, ingredients already at home, dinner subtotal and budget together. A swap previews its effect on packages and dollars. | **Review 10 groceries** for the original menu |
| **Review groceries** | Show the exact location, price check time, products, pack sizes and counts. Tapping a product shows the dinners it covers. Let the shopper fix an unsuitable match. Keep **Use a shopping list instead** visible. | **Add to Walmart cart** only with a supported direct add. Use **Review at retailer** when another selection step is required. |
| **Your store cart** | Open the retailer for final review and checkout. When the integration can confirm the result, state what was added and what is unresolved. Meals and cooking instructions remain easy to reopen. | **Review cart at retailer** if a separate handoff is needed |

Shopping-list checkboxes, a retailer directory and a cheapest-store ranking can move off the main Sunday path. Receipt prices remain historical. Show pickup, delivery and in-store pricing in the context of the selected method. A published discount applies only when the shopper meets its conditions. A comparison with another store is worthwhile when both complete baskets can be priced on comparable terms and the shopper is open to switching.

**Trust at the handoff.** Read and reconcile products already in the cart if the retailer permits it, or let the shopper mark an existing pack as covering the plan. Preserve other groceries and identify which total represents dinner additions. If eight of ten products transfer, name the eight confirmed products and the two still needed. If the response is lost, reopen the retailer cart for review before retrying. A link opening on the right website proves navigation. The shopper or a retailer response must confirm item quantities before the pilot records a successful add.

**Next Sunday.** Suppose the household made the fajitas twice and skipped the bowls. Offer to keep fajitas as a favorite and ask whether they still want to cook the bowls and have their ingredients. Reprice this week's additions at the chosen store. One useful memory should save a decision without turning the phone into a pantry ledger.

## Where I would spend the next two Sundays

Reuse the app's existing ingredient aggregation, pantry subtraction and whole-pack calculations. Its planner already considers combinations within a budget. The next product work is ranking dinners the household will eat, matching to actual store products and reviewing a cart addition. A broader recipe catalog or more screens will not resolve whether a shopper trusts the handoff. [Planner](../ios/PantryPlan/Core/Planner.swift) · [Basket engine](../ios/PantryPlan/Core/Engine.swift)

Start with five Bentonville households that already use grocery pickup. On the first Sunday, record the cap and how long their ordinary menu-to-cart process takes. Give each household one proposed menu based on checked pickup prices and observe which meals they keep, what they change, time spent correcting the basket, and the amount for those dinner items **in the retailer's cart**. A researcher can prepare product matches and the shopper can perform the add during an assisted pilot. Record staff preparation separately. On the second Sunday, see who returns, which meals were cooked, and whether favorites or skipped meals change the new plan. Ask returning households whether they would buy a further week at a stated pilot price and count actual purchases separately from interest.

My proposed investment threshold is three of five households accepting a menu, using it to assemble a real cart and cooking at least two dinners, with at least two of those households returning the next Sunday. Compare time to their ordinary routine, the final dinner subtotal to their cap, and the number of corrections with each transfer method. Mark honestly whether the transfer was direct, assisted or list-based. For the first live integration, also require evidence that one retailer officially supports the intended product and pricing use and that a test handoff preserves exact quantities and other groceries. These are decisions for a small trial. If people accept the meals but rebuild the cart themselves, focus on product matching. If they reject the dinners before seeing the cart, work on menu fit first.

## Retailer routes to verify

**First trial without partner access.** Create a fresh shared Walmart list for a test menu, enter the actual products and quantities manually, and have the shopper open it after selecting their usual store. Walmart shows an **Add all to cart** action on shared consumer grocery lists. Verify that the receiving shopper's store, quantities, available items, and pre-existing cart survive the handoff. Keep their own groceries private. This could let the first household experience a real cart on Sunday while the operator does the matching behind the scenes. A public button confirms the interface exists. Its behavior for our basket still needs a real trial. [Example of Walmart's shared-list interface](https://www.walmart.com/lists/shared/WL/102c4d1c-7954-423f-8625-026c89729dd2)

Use the Walmart-only routine as a baseline. The Bentonville store already advertises shoppable recipes, and eMeals describes matching groceries to products at a shopper's local Walmart. Ask whether starting from a dollar cap and repricing the entire week after a dinner swap makes Pantry Plan worth opening alongside tools the household can already use. [Walmart #100 meal planning](https://www.walmart.com/store/100-bentonville-ar/food-delivery-meal-planning) · [eMeals Walmart handoff](https://support.emeals.com/portal/en/kb/articles/walmart-1-click)

Walmart describes store-specific shopping and a shoppable-cart handoff in its Online Pickup and Delivery program. Pantry Plan's project record documents an access request process and lacks a verified end-to-end trial. Target Walmart Supercenter #100 for pickup and check the actual destination, quantities, availability and refreshed prices in an authorized test. [Walmart OPD](https://walmart.io/docs/opd/taxonomy/grocery-introduction) · [Project feasibility record](../WALMART-FEASIBILITY.md)

Instacart's published shopping-list route opens a page where the shopper chooses a store, reviews products and adds them. It is a candidate for an assisted flow for eligible Bentonville stores. Check Harps and ALDI coverage at the shopper's location, fulfillment method, production access and the displayed prices. Pantry Plan has yet to demonstrate that this fills a shopper's existing Harps or ALDI retailer cart. Use an in-person list when that is the shopper's preference. The project's Kroger simulator pilot contains useful review and retry patterns. [Instacart shopping-list flow](https://docs.instacart.com/developer_platform_api/api/products/create_shopping_list_page) · [Project Kroger pilot](../KROGER-PILOT.md)
