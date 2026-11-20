# Sunday dinner budget to store cart: an independent rethink

Claude Opus 5.5 · November 17, 2026 · Product design only. No code changes, accounts, sign-ins, requests or cart actions.

## The recommendation

1. **Keep the owner's Sunday promise, but treat the week's budget as the product and the cart as a handoff.** Walmart's newsroom now says its Sparky assistant writes recipes and adds their ingredients to the shopper's cart ([Oct 30, 2026](https://corporate.walmart.com/news/2026/10/sparky-shopping-assistant-expansion)). That post doesn't describe a week of dinners checked against a dollar limit, packages shared across dinners, or a record of what's left at home. Pantry Plan has to win on those, because the cart step alone is now something Walmart's free app advertises.
2. **Show one complete menu with priced swaps**, not a choice among menus. Each swap shows the dollar change and which packages come and go.
3. **The budget covers dinner additions.** These are the whole packages Pantry Plan adds for these dinners, at the price the chosen store shows for the chosen fulfillment, before tax and fees. It doesn't cover the checkout charge. An unpriced item keeps the result open.
4. **Ask only questions that change the cart.** Something at home matters only when it removes a whole package. A household can get a first plan without a photo, a pantry inventory or a recipe catalog.
5. **Start with Walmart as a pre-filled handoff that the shopper checks.** None of the Walmart routes documented on the pages I read tells the app what actually landed in the cart, so the design shouldn't pretend otherwise. Harps and ALDI get the shopping list for now. Their online stores run on Instacart, and Instacart's developer platform isn't taking new applications. Kroger has no stores in Northwest Arkansas.
6. **Test over two Sundays with five Walmart households, owner-checked prices and Walmart item links, and no new fixed costs.** Build the first live integration (Walmart's pickup and delivery API for one store) only if households cook the dinners, come back unprompted, and see a Walmart subtotal within budget, and prefer this to Walmart's own assistant.

## What this is based on

- **Repository.** I read CLAUDE.md, HANDOFF.md, the brief, the current direction in [PANTRY-PLAN-RETHINK.md](../PANTRY-PLAN-RETHINK.md), [WALMART-FEASIBILITY.md](../WALMART-FEASIBILITY.md), [KROGER-PILOT.md](../KROGER-PILOT.md), [ORDER-HISTORY-ACCESS.md](../ORDER-HISTORY-ACCESS.md), [PRODUCT.md](../PRODUCT.md) and the Swift `Core` files for the engine, planner, meals, store quotes, local stores and sample data. I didn't run the app or a simulator.
- **Arithmetic.** Every dollar figure in section 2 comes from the project's own web engine (`src/meals.js`, `src/planner.js`), run against an illustrative catalog in a scratch script that isn't part of the project. The catalog is in the appendix, so anyone can rerun it. The Swift engine ports the same rules (`ios/PantryPlan/Core/Engine.swift:1`).
- **Sources.** I read primary retailer and tax sources on November 17, 2026. The links are in section 6.
- **Figma.** I couldn't open the Figma rethink screens because the connector account still has no access to the file. I relied on the brief's description of an earlier list-first flow built around a sample scan.

## 1. The promise and the money rules

**Promise:** "Tell us what you can spend on dinners. We'll pick dinners you'll actually cook that fit it at your store, and fill your cart or your list."

The $40 is a ceiling on dinner additions. It covers only what Pantry Plan decides, and it matches a number the shopper can check in the retailer's cart. The checkout charge also includes tax, fees and anything else in the order.

| Topic | Rule | What the shopper sees |
| --- | --- | --- |
| Whole packages | The full price of every package bought this trip counts, even when part is left over. Needs across dinners are added together before rounding up to packages. | "Kept for next week: 1 lb chicken, 5 onions." Leftovers are never counted as savings. |
| Food at home | It's subtracted once, and only when the shopper confirms there's enough for these dinners. A partial amount matters only if it removes a whole package. | "Have rice for 1 cup?" instead of an inventory. |
| Unknown price | It's never treated as $0. The budget result stays open. | "Can't confirm $40 yet: 1 item has no Walmart price." |
| Tax | It's left out of the budget and shown for information. Arkansas has charged no state tax on food since January 1, 2026, but city and county taxes still apply. Bentonville's rates are 2% city plus 1% Benton County. | "Walmart adds local tax, about $0.74 here." |
| Fees | They're left out of the budget because they depend on the whole order and on membership. Walmart pickup is free over $35, and smaller orders pay a below-minimum fee. Standard delivery costs non-members $9.95. | When additions are under $35: "If this is all you order, Walmart adds a below-minimum pickup fee." |
| Discounts | Only the price the store shows for the item counts, so a Rollback is simply the price. Conditional offers aren't counted. These include coupons, "spend $35, save $5" deals (one was showing on Harps' online store today) and member prices. | "Offers applied at checkout aren't counted." |
| Retailer cart | Pantry Plan can't see the retailer cart, so the check covers only what Pantry Plan adds. | "Things already in your Walmart cart stay. If one of these is already there, Walmart may raise its quantity." |
| Sold by weight | Fixed-size packages are preferred. If a weighed item is used, its estimate counts and is marked. The current quote contract rejects variable weight (`StoreQuotes.swift:140`). | "Estimated. Final price by weight." |
| Substitutions | When an item runs out, Walmart offers a substitute that the shopper can accept, decline or return, and charges the substitute's price. | After pickup: "Anything swapped or missing?" The answer keeps next week's leftovers right. |

Sources: [DFA state rates](https://www.dfa.arkansas.gov/office/taxes/excise-tax-administration/sales-use-tax/sales-use-tax-rates/state-sales-use-tax-rates/) (food 0.000% from January 1, 2026) · [Arkansas House on Act 1008](https://www.arkansashouse.org/news/post/33121/2025-legislation-with-january-1-2026-effective-date/) (local taxes still apply to food) · [DFA city and county table, Jan–Mar 2026](https://www.dfa.arkansas.gov/wp-content/uploads/cityCountyTaxTable_Jan_Mar_2026.pdf) (Bentonville 2.000%, Benton County 1.000%; local rates can change quarterly) · [Walmart fees](https://www.walmart.com/help/article/the-walmart-site-and-app-experience/27f2678cb25a40a7b57a359fec3ca67f) · [Walmart substitutions](https://www.walmart.com/help/article/substitutions-for-store-pickup-and-delivery-items/c8dd3973509b42488da66a362af4666d)

## 2. One Sunday, worked through

**Every price in this section is invented for illustration and isn't a Walmart price.** Package sizes are typical but unverified. Recipes are sized for two and haven't been kitchen-checked.

### Setup, Sunday at 10:05 am

The household is two adults planning three dinners with $40 for dinner groceries. They shop at Walmart Supercenter #100 in Bentonville and will pick up. They confirm they have rice and oil. They don't add a receipt, enter a pantry or browse recipes.

### The plan Pantry Plan proposes: $31.50

1. Sheet-pan chicken fajitas
2. Chicken and black bean burrito bowls
3. Egg fried rice

The basket is 13 groceries in 15 packages, $31.50 of the $40. The fajitas and bowls share the chicken, salsa, cheese and taco seasoning. If each dinner's groceries were rounded up to packages separately, the same week would cost $45.18 ($21.29 + $16.38 + $7.51), which is over budget. Counting the shared packages once is what makes this week fit.

**Why this menu.** Inside the ceiling, the proposed planner ranks dinners in this order:

1. How likely the household is to cook them.
2. Variety: no more than two nights of one main ingredient or one cuisine.
3. Fewer packages.
4. Lower cost.

In week one, the owner's ranking of familiar staples stands in for "likely to cook" until pilot data replaces it. This example assumes fajitas and burrito bowls rank highest.

Today's planner ranks by number of different recipes, then by cost (`ios/PantryPlan/Core/Planner.swift:47-51`). On this catalog it would pick fajitas, burrito bowls and quesadillas for $23.99, three Tex-Mex nights. The proposed ranking changes a written product invariant and needs the owner's approval. The swaps households make in the pilot should settle which default they keep.

### One swap: egg fried rice becomes quesadillas

They tap **Swap** on egg fried rice and choose "Not for us." These replacements keep them under $40:

| Replacement | New subtotal | Change | Package counts |
| --- | ---: | ---: | --- |
| Black bean and corn quesadillas | $23.99 | −$7.51 | Eggs, peas and carrots, soy sauce and green onions all go from 1 to 0. **Nothing is added**, because the quesadillas finish the tortillas, cheese, beans and corn already in the basket. The note says this makes three Tex-Mex nights. |
| Red beans and rice with smoked sausage | $30.61 | −$0.89 | The same four come off. Sausage, kidney beans and Cajun seasoning go from 0 to 1, and peppers go from 2 to 3. It uses the rice and the onion bag already in the basket. |
| Turkey marinara penne | $31.52 | +$0.02 | The same four come off. Ground turkey, penne and marinara go from 0 to 1. |

They take the quesadillas. Because they chose "Not for us," egg fried rice won't be offered to this household again.

### The accepted plan: products, packages and arithmetic

| Walmart product (illustrative) | Needed by the three dinners | Packages | Illustrative price | Line |
| --- | --- | ---: | ---: | ---: |
| Frozen boneless chicken breasts, 2.5 lb bag | 12 oz fajitas + 12 oz bowls = 24 oz | 1 | $8.97 | $8.97 |
| Green bell pepper | 2 fajitas | 2 | $0.84 | $1.68 |
| Yellow onions, 3 lb bag (about 6) | 1 fajitas | 1 | $2.97 | $2.97 |
| Flour tortillas, 8 in, 10 ct | 6 fajitas + 4 quesadillas = 10 | 1 | $2.28 | $2.28 |
| Taco seasoning, 1 oz packet | ¾ oz + ¾ oz = 1½ oz | 2 | $0.68 | $1.36 |
| Medium salsa, 16 oz jar | 4 + 4 + 2 oz = 10 oz | 1 | $2.24 | $2.24 |
| Shredded cheese, 8 oz bag | 2 + 2 + 4 oz = 8 oz | 1 | $2.47 | $2.47 |
| Black beans, 15.25 oz can | ½ can bowls + ½ can quesadillas = 1 can | 1 | $0.84 | $0.84 |
| Frozen corn, 12 oz bag | 5 + 2½ oz = 7½ oz | 1 | $1.18 | $1.18 |
| White rice | 1 cup, bowls | at home | — | $0.00 |
| Oil | 2 tbsp | at home | — | $0.00 |
| **Dinner additions** | | **11 packages, 9 groceries** | | **$23.99** |

That leaves $16.01 under the $40. They'll keep 1 lb of chicken, 5 onions, about 6 oz of salsa and about 4½ oz of corn for next week.

### At the cart step: one higher price and one missing price

With live prices, Pantry Plan checks again just before sending. In the pilot, the shopper sees these differences in Walmart's cart instead, and the test records them.

- **Higher price.** The 2.5 lb chicken bag now shows $10.97, up from $8.97 at planning time. The shopper chooses between two options:
  - **Keep the 2.5 lb bag.** The total becomes $25.99, with 1 lb left for next week.
  - **Use the 1.5 lb bag at $7.48.** It holds exactly the 24 oz both dinners need, and the total becomes $22.50.

  They keep the larger bag.
- **Missing price.** Taco seasoning has no Walmart price at #100 right now, so the screen reads "$24.63 plus 1 item without a price. Can't confirm $40 yet." The shopper chooses one of three options:
  - **I have chili powder and cumin.** The total is $24.63.
  - **Use fajita seasoning.** Two 1.12 oz packets make the total $26.19.
  - **Choose it at Walmart.** The total stays unconfirmed.

  They use their own spices.
- **Sent to Walmart.** The order is 8 groceries in 9 packages, **$24.63 of $40**. Two things aren't included. One is about $0.74 of Bentonville local tax at 3%. The other is Walmart's below-minimum pickup fee, which applies if nothing else is ordered, since $24.63 is under $35.

### If they had added last week's receipt

This step is optional. Suppose the receipt photo shows a 13 oz smoked sausage bought on November 9. Pantry Plan asks "Still have it?" and they answer "Yes, unopened." Dinner 3 then becomes red beans and rice with that sausage, and the week costs **$27.14 instead of $31.50**.

Pantry Plan asks only about receipt lines that could change a dinner or a package. It leaves unreadable lines alone rather than guessing. Recognition is untested, so in the pilot a person reads the receipt and tells the household so. Receipts can show a store address and partial card numbers. Keep the photo on the phone, or discard it once it has been read.

### If the budget were too small

Suppose the same household had entered $15 on that first Sunday. If at most one dinner can repeat, no three-dinner week fits. The closest is $16.52: egg fried rice twice plus quesadillas. Pantry Plan asks about the one grocery that would close the gap:

> **No 3-dinner week fits $15 at Walmart #100. The closest is $16.52.**
> [I have eggs: plan it for $13.25] [Plan it at $16.52] [Allow one dinner 3 nights: $9.57]

Today's planner would silently propose egg fried rice three nights for $9.57.

### Next Sunday, after a skipped meal and a new favorite

During the week, they tap **Make again** on the fajitas and skip the quesadillas. Pantry Plan put those packages in the cart, so it already knows what was bought, and no photo is needed. On Sunday it asks about only the items that could change this week's cart: 1 lb of frozen chicken, 4 tortillas, about 4 oz of cheese, frozen corn, the opened salsa and 5 onions. They throw out the opened half can of black beans. Pantry Plan never judges whether food is still good.

The planner proposes the skipped quesadillas again, the favorite fajitas, and red beans and rice as the new dinner. Egg fried rice stays excluded. With the confirmed leftovers and their own spices remembered, the week costs **$13.89 (7 groceries, 9 packages), compared with $29.25** for the same dinners without the leftover check.

Tortillas show why leftovers matter only when they remove a package. They have 4 and need 10, so they still buy a 10-pack. Next Sunday is easier in five ways:

- Setup is already filled in.
- The leftovers question is six taps.
- The favorite comes back.
- The rejected dinner stays away.
- Product choices such as "use our own spices" carry forward.

## 3. Two ways to deliver the promise

| | **A. One complete menu with priced swaps** (recommended) | **B. Choose one of two or three whole menus** |
| --- | --- | --- |
| First thing the shopper does | Read 3 dinners, then tap **Use these dinners** or **Swap**. | Read 6 to 9 dinners and pick a menu. |
| Taps to a cart when the menu works | 3 | 4 |
| Showing the cost of variety | It's in the swap sheet (−$7.51, nothing new to buy). | It's side by side ($23.99 against $31.50). |
| What Pantry Plan learns | Accepted or rejected for each dinner, with a reason. | Which bundle won, but not why. |
| Package sharing | A swap can break it, and the sheet shows the effect. | Each menu shares packages internally. |
| Prices needed up front | 3 dinners plus about 6 swap candidates | 6 to 9 dinners |
| Main way it fails | Two rejected dinners put the planning work back on the shopper. | Too many choices, or anchoring on the cheapest menu instead of the one they'll cook. |

**Pick A.** On Sunday the shopper asked to be told what to cook, and A answers in one screen. Its per-dinner reasons also train next week better. B's one real advantage is showing the price of variety, and A keeps that by putting the cheaper sharing options first in the swap sheet. **Switch to B** if the pilot averages more than one swap per household in week one, or if two or more households reject two of the three dinners.

## 4. iPhone screens, in order

The shortest route is: open, tap **Plan 3 dinners**, tap **Use these dinners**, tap **Add ingredients to my Walmart cart**, then tap **Open Walmart**. That's four taps from a prefilled setup to Walmart's checkout, and a swap adds two more.

```
1  THIS SUNDAY
   People ................................ 2  [–][+]
   Dinners ............................... 3  [–][+]
   For dinner groceries .................. $40
   Store ....... Walmart #100 Bentonville · Pickup  ›
   Already have ......... [Rice ✓] [Oil ✓] [+ add]
   We don't eat ......... [+ add]
   Add last week's receipt or a photo (optional)
   [ Plan 3 dinners ]                         ← primary
```

```
2  YOUR 3 DINNERS                       $31.50 of $40
   Walmart #100 pickup prices, checked 10:05 am
   1 Sheet-pan chicken fajitas                [Swap]
     Shares chicken, salsa and cheese with 2
   2 Chicken & black bean burrito bowls       [Swap]
     Uses your rice
   3 Egg fried rice                           [Swap]
     Uses your rice and oil
   13 groceries · whole packages · tax and fees not included
   [ Use these dinners ]                      ← primary
```

```
2a INSTEAD OF EGG FRIED RICE
   Why? (optional)   [Not this week]  [Not for us]
   Black bean & corn quesadillas      $23.99   −$7.51
     Nothing new to buy · makes three Tex-Mex nights
   Red beans & rice with sausage      $30.61   −$0.89
     Adds sausage, kidney beans, Cajun seasoning, 1 pepper
   Turkey marinara penne              $31.52   +$0.02
     Adds ground turkey, penne, marinara
   [ Use quesadillas ]                        ← primary, follows the selected row
```

```
3  YOUR WALMART CART               9 groceries · 11 packages
   Walmart #100 · Pickup · prices checked 10:05 am
   Chicken breasts, frozen, 2.5 lb bag    1   $8.97  [Have it]
   Shredded cheese, 8 oz                  1   $2.47  [Have it]
   Flour tortillas, 8 in, 10 ct           1   $2.28  [Have it]
   … 6 more
   Dinner additions      $23.99   ($16.01 under $40)
   Not included: local tax (about 3% here), Walmart's fee under $35
   Kept for next week: 1 lb chicken, 5 onions, some salsa and corn
   [ Add ingredients to my Walmart cart ]     ← primary
   Use a shopping list instead
```

```
3a 2 THINGS CHANGED SINCE 10:05
   Chicken breasts, 2.5 lb bag: now $10.97 (was $8.97)
     ● Keep it: $25.99, 1 lb left for next week
     ○ 1.5 lb bag, $7.48, exactly the 24 oz you need: $22.50
   Taco seasoning: no Walmart price at #100 right now
     ● I have chili powder and cumin
     ○ Fajita seasoning, 2 × 1.12 oz: $1.56
     ○ Choose it at Walmart (total can't be confirmed)
   New total $24.63 of $40
   [ Update and add to cart ]                 ← primary
```

```
4  OPENING WALMART
   8 groceries go to your Walmart cart. Pantry Plan can't see
   that cart, so check it before checkout: these 8 should come
   to $24.63 before tax.
   [ Open Walmart ]                           ← primary
   On return:  Did all 8 make it?  [Yes]  [Some are missing]
```

```
5  THIS WEEK
   Sheet-pan chicken fajitas        [ Start cooking ]   ← primary on each dinner
                                    Made it · Skip · ♥ Make again
   Chicken & black bean bowls       [ Start cooking ]
   Black bean & corn quesadillas    [ Start cooking ]
```

```
6  NEXT SUNDAY
   Last week: fajitas ♥ · bowls ✓ · quesadillas skipped
   Still at home from that order?
   1 lb frozen chicken ............... [Yes] [No]
   4 tortillas ....................... [Yes] [No]
   About 4 oz shredded cheese ........ [Yes] [No]
   Frozen corn ....................... [Yes] [No]
   Opened salsa ...................... [Still good] [Toss]
   Half can of black beans ........... [Still good] [Toss]
   [ Plan next week ]                         ← primary
```

```
L  SHOPPING LIST · Walmart #100, in store      (from "Use a shopping list instead")
   Produce        Green bell pepper ×2 · Yellow onions, 3 lb ×1
   Frozen         Chicken breasts, 2.5 lb ×1 · Frozen corn, 12 oz ×1
   Dairy          Shredded cheese, 8 oz ×1
   Pantry         Black beans ×1 · Salsa, 16 oz ×1 · Tortillas, 10 ct ×1
   About $24.63 at Walmart pickup prices; shelf prices may differ
   [ Done shopping ]                          ← primary
```

If the store row says "In store," screen 3's primary button becomes **Show my shopping list**, and the cart becomes the secondary action.

## 5. What "add to my cart" can honestly mean

| Mode | What happens | Where it exists today |
| --- | --- | --- |
| **Confirmed add** | A retailer API puts specific products and quantities into the signed-in shopper's existing cart and reports success. | Kroger's Cart API, but no Kroger stores are near Bentonville. |
| **Pre-filled handoff** | Pantry Plan opens the retailer with chosen products, but nothing reports back what was added. | Walmart documents an add-to-cart link. Its pickup and delivery API offers an Add To Cart service, gated by partner review. |
| **Assisted handoff** | The shopper still picks products: one link per item, or a hosted list such as Instacart's. | Walmart item pages. Instacart is closed to new developers. |
| **Plain list** | Shopping in person with checkboxes. | Already built (`ShoppingPresentation.swift`). |

What the shopper sees in each situation:

- **Everything goes through.** "9 items are in your Walmart cart. Walmart's cart is the final word on price. These should total $24.63." The button is **Open Walmart to check out**.
- **Only some products transfer.** "7 of 9 added. Not added: green onions (not available for pickup at #100 today) and taco seasoning (no match)." Each item offers **Choose at Walmart**, **Swap the dinner**, **I have it** or **Leave it out**. The total stays unconfirmed until each item is resolved.
- **Stock changes after sending.** Walmart's substitution rules apply at pickup. Afterward, "Anything swapped or missing?" keeps next week's leftover check accurate.
- **The request is interrupted.** "We couldn't confirm whether Walmart received these. Some may already be in your cart. Check it before trying again, because sending again could add them twice." The buttons are **Open my Walmart cart**, then **Everything's there** or **Send only what's missing**. Pantry Plan never retries on its own.
- **Groceries are already in the cart.** "Things already in your Walmart cart stay. The $40 check covers only these 8. If one of them was already there, Walmart may raise its quantity."
- **No access to the preferred store.** "Walmart's cart isn't connected to Pantry Plan yet. Open each item in Walmart (8 links), or shop from a list." The pilot counts this as an assisted handoff, never as a cart add.
- **Checkout stays with the shopper.** Pantry Plan never picks a pickup time, enters payment or places an order.

## 6. Retailer routes for Bentonville (checked November 17, 2026)

| Route | Store and fulfillment | Prices and availability come from | Access required | Tested |
| --- | --- | --- | --- | --- |
| [Walmart pickup and delivery (OPD) APIs](https://walmart.io/docs/opd/stores-recipe/grocery-introduction) | A Walmart store, for pickup or delivery | The [realtime endpoint](https://walmart.io/docs/opd/stores-recipe/catalog-pricing-and-availability-realtime): current price, unit price, availability and a per-order limit, for up to 20 offers at 1 store per call. It also describes an Add To Cart service that puts items in the customer's Walmart cart. | An Impact affiliate account, then an access request. A Walmart business manager judges fit for a private partner network and may not answer. OAuth credentials. | Nothing requested or called. |
| [Walmart affiliate API, Product Lookup](https://walmart.io/docs/affiliates/v1/product-lookup) | Walmart.com items | Real-time price and availability by ZIP code, or by store with extra business approval. Responses include an `affiliateAddToCartUrl` (`affil.walmart.com/cart/addToCart?items=<itemId>`). | A walmart.io app with an uploaded public key ([quick start](https://walmart.io/docs/affiliates/v1/quickstart)) and an Impact publisher ID. The [affiliate agreement](https://affiliates.walmart.com/terms) (June 2026) bars price tracking or price-alert features, says Walmart's own price governs, and forbids storing Walmart customer account information. Older walmart.io terms limit use to affiliate advertising without written permission ([WALMART-FEASIBILITY.md](../WALMART-FEASIBILITY.md)). | Nothing called. The pages I read didn't document syntax for several items or quantities in one link. |
| Walmart item links | Whatever fulfillment the shopper picks in Walmart's app | Walmart's own page at the moment it opens | None for linking. The owner maps each grocery to an item ID. | The app has "Find at Walmart" search links (`PricesView.swift:256`). |
| [Instacart Developer Platform](https://company.instacart.com/business/developers) | Instacart retailers. [Harps' delivery help](https://delivery.harpsfood.com/help/section/1289447635/3657011174) is an Instacart help center, and [ALDI's terms](https://www.aldi.us/terms) name Instacart as its online service. The shopper picks the store and products. | Retailer-set Instacart prices, which can differ from the shelf and aren't returned to the developer. The [shopping-list endpoint](https://docs.instacart.com/developer_platform_api/api/products/create_shopping_list_page) returns only a link. | Not accepting new applications, with no waitlist. The [terms](https://docs.instacart.com/developer_platform_api/guide/terms_and_policies/developer_terms) (sections 3.5(k)(iv) and 3.5(l)) bar priced items from more than one retailer on a screen, and moving or comparing baskets between retailers. | Nothing. |
| Kroger Public API | Kroger stores. [Kroger's Arkansas page](https://www.kroger.com/stores/grocery/ar) lists 13 cities, none in Northwest Arkansas. Its "Benton" is near Little Rock. | Products API, by store | Free developer registration plus the shopper's sign-in | Pilot code runs only in a debug build through a gateway on the Mac (`LocalStores.swift:181`, [KROGER-PILOT.md](../KROGER-PILOT.md)). No live run is recorded. |
| Plain list | Any store, in person | The shelf, optionally recorded by the shopper | None | The existing checklist, covered by host logic tests. Not yet tried by shoppers. |

**What this means:**

- **Walmart.** Its own APIs are the only documented way to get Bentonville store prices and fill a cart, and both need Walmart's permission for this use. Neither route, as documented on the pages I read, reports back what landed in the cart.
- **Harps and ALDI.** They're shopping-list stores for now.
- **Kroger.** The pilot is useful engineering but irrelevant to Bentonville.

The bigger product risk is Sparky. Walmart's June 2025 post described meal plans added to the cart as something coming later ([source](https://corporate.walmart.com/news/2025/06/06/walmart-the-future-of-shopping-is-agentic-meet-sparky)). The October 2026 post lists recipe-to-cart among new capabilities for U.S. customers, without a launch date for each one. These are company statements, not independent verification.

## 7. What can disappear from the current app

The current app has three tabs: Meals, Shopping List and More (`PantryPlanApp.swift:45-61`). More holds Pantry, Saved weeks, Store order history and Settings (`MoreView.swift:17-29`).

| Remove or move | Replacement |
| --- | --- |
| Pantry inventory screen | "Already have" chips, **Have it** on cart rows, and the next-Sunday leftover check |
| Store order history (no provider exists) | Remove it. The app's own record of what it sent covers next week. |
| Fictional "Example Mart" prices in the shopper's path (`SampleData.swift:7`) | No dollar total without a real store price source. Sample data stays for development. |
| Price book and shelf-price editor as a main path | Optional, only in list mode |
| AI composer and gateway settings | Out of the first version. Revisit later for "swap because…". |
| Local stores page and Kroger pilot | The store row in setup |
| Saved weeks list | "Last week" plus favorites. Snapshots stay internal as the purchase record. |
| Extra groceries | List mode only, outside the dinner budget |

Keep the engine and its aggregation, pantry subtraction and whole packages; the planner, with the new ranking; swaps and undo; checklist reconciliation; cooking steps; the store-quote trust contract (`StoreQuotes.swift:40-46`); and backup in Settings.

## 8. Comparing stores

Leave comparison out of the first version. The store is chosen once, and a shopper who knows where they're going finishes there. Show a comparison only when all three of these are true:

1. Both stores have complete, same-day prices for the whole basket.
2. The shopper has said they'd consider both.
3. The difference is large enough to change a trip (for example, at least $5 and 10%).

Right now nothing qualifies. Instacart's terms bar the multi-retailer display, Harps and ALDI warn that online prices can differ from the shelf, and there's no approved feed. In the pilot, ask whether a known difference of $5 would have changed their store.

## 9. The two-Sunday test

**Who.** Five households in or near Bentonville, drawn from people who already expressed interest. Each should shop at Walmart #100 or a nearby Walmart and cook at home at least three nights a week. At least three should use pickup or delivery, and no more than two shop in person. Count everyone invited and everyone who declines. Five households give direction, not proof.

**Owner prep (no new fixed costs):**

- **Dinners.** Kitchen-check 12 to 15 dinners and map about 40 groceries to Walmart #100 item IDs and sizes.
- **Prices.** On Saturday evening, check Walmart #100 pickup prices for those items and label the sheet with when they were checked. Show prices only to the participants and never publish them.
- **Cart link.** On the owner's own Walmart account, test whether one add-to-cart link can carry several items and quantities. If it can't, use per-item links.
- **Delivery.** Run the screens as a phone web page on free hosting, or as the same steps by message using the engine. Neither needs Apple's $99 developer fee.

**Sunday 1 (moderated, about 20 minutes, on the household's own phone):**

1. Ask how they planned last week and how long it took.
2. Run setup, the plan, swaps (with reasons), cart review and the handoff. Stop before checkout.
3. Capture a cropped screenshot of the Walmart cart lines for the plan's items.
4. After pickup, take an optional receipt photo for substitutions.

**Midweek:** On Wednesday and Saturday, one tap: Made it, Skipped or Make again.

**Sunday 2 (unmoderated):**

1. Use the same link, prefilled, with the leftover check from week one's cart.
2. Send no reminder before 6 pm. One neutral reminder after that is counted separately.
3. Afterward, have a 10-minute call. Cart users make the same request in Walmart's app (Sparky) and say which they'd use next Sunday, and why.

| Question | Measurement | Proposed pass (not validated) |
| --- | --- | --- |
| Do they accept the meals? | An accepted plan on Sunday 1 with at most one swap, within 5 minutes, without help | 4 of 5 |
| Do they cook them? | Planned dinners cooked each week | At least 2 of 3 in both weeks, for 3 of 5 |
| Does the basket fit at retailer review? | Walmart's subtotal for exactly the plan's lines, before checkout, compared with Pantry Plan's quote. Log every gap's cause: price change, stock, product choice or weight. | Every basket stays within budget, and 4 of 5 are within 5% of the quote |
| Does the handoff save work? | Time from **Use these dinners** to a cart ready for checkout, taps, and products changed in Walmart, compared with their stated usual time | Median of 10 minutes or less, less than their usual for most cart users, and 3 of 5 say it was less work |
| Do they come back? | Week two started before any reminder | 3 of 5 |
| Pantry Plan or Walmart's assistant? | Their choice for next Sunday, after trying both | 3 of the cart users choose Pantry Plan, for a reason they can name |
| Handoff mode | Confirmed add, pre-filled, item links or list, for each household each Sunday | Reported, not scored |

Leave payment out of these two Sundays. Add a paid third week only if the results pass.

**What justifies building the first live integration.** All of the passes above, plus evidence that the remaining gaps come from price timing (which live prices fix) rather than product mapping. If both hold:

1. Request Walmart's pickup and delivery API access, and include the pilot results.
2. Build store prices and add-to-cart for one store and one mode: Walmart #100 pickup. Keep the pre-filled link as the fallback.
3. If Walmart doesn't answer in about four weeks, choose between the affiliate API, with written permission for this use, and staying list-first.

**Results that would change the idea:**

- **Most cart users prefer Walmart's assistant.** Don't build a Walmart cart integration. Refocus on what that assistant doesn't advertise, such as the week's budget, leftovers and in-person lists for Harps and ALDI shoppers, or stop.
- **Most households choose the shopping list, or the cart path saves no time.** Build a list-first product with no retailer integration.
- **Three or more households reject two dinners, or cook fewer than two.** Fix the food before anything else.
- **Quotes miss Walmart's subtotal by more than 10%, or baskets go over budget at review.** If the cause is mapping or package errors, fix them. If prices drift, live prices are a precondition for the promise. Without them, it becomes "about $X."
- **One household or none returns in week two.** The weekly habit isn't there. Revisit dinner packs or stop.

## 10. Decisions for the owner

1. Approve testing the new ranking (likely to cook, then variety, then fewer packages, then cost) in place of variety then cost. It changes a written product invariant.
2. Approve the budget definition: dinner additions before tax and fees, at the chosen store's shown prices.
3. Approve a Walmart-only budget pilot, with Harps and ALDI as list-only for now.
4. Decide whether to include the comparison with Walmart's assistant.
5. Choose how to run the screens in the test: a phone web page or messages.

## Appendix: the illustrative catalog behind section 2

All prices are invented. Each dinner serves two, and none is kitchen-checked.

| Dinner | Quantities for two |
| --- | --- |
| Sheet-pan chicken fajitas | 12 oz chicken, 2 bell peppers, 1 onion, 6 tortillas, ¾ oz taco seasoning, 4 oz salsa, 2 oz cheese, 1 tbsp oil |
| Chicken and black bean burrito bowls | 12 oz chicken, 1 cup dry rice, ½ can black beans, 5 oz frozen corn, 4 oz salsa, 2 oz cheese, ¾ oz taco seasoning, 1 tbsp oil |
| Egg fried rice | 1 cup dry rice, 4 eggs, 6 oz frozen peas and carrots, 3 tbsp soy sauce, 3 green onions, 2 tbsp oil |
| Black bean and corn quesadillas | 4 tortillas, ½ can black beans, 2½ oz corn, 4 oz cheese, 2 oz salsa |
| Turkey marinara penne | 8 oz ground turkey, 8 oz penne, 12 oz marinara, 1 oz cheese, 1 tbsp oil |
| Red beans and rice with smoked sausage | 13 oz smoked sausage, 1 can kidney beans, 1 onion, 1 bell pepper, 2 tsp Cajun seasoning, 1 cup dry rice, 1 tbsp oil |

| Package and illustrative price | | | |
| --- | --- | --- | --- |
| Frozen chicken breasts, 2.5 lb, $8.97 | Bell pepper, each, $0.84 | Yellow onions, 3 lb (about 6), $2.97 | Flour tortillas, 10 ct, $2.28 |
| Taco seasoning, 1 oz, $0.68 | Salsa, 16 oz, $2.24 | Shredded cheese, 8 oz, $2.47 | Black beans, 15.25 oz, $0.84 |
| Frozen corn, 12 oz, $1.18 | Eggs, 12 ct, $3.27 | Frozen peas and carrots, 12 oz, $1.18 | Soy sauce, 15 fl oz, $2.18 |
| Green onions, bunch (about 6), $0.88 | Ground turkey, 1 lb, $4.47 | Penne, 16 oz, $1.18 | Marinara, 24 oz, $1.88 |
| Smoked sausage, 13 oz, $3.47 | Kidney beans, 15.5 oz, $0.84 | Cajun seasoning, 2.5 oz, $1.47 | Rice and oil: at home |

The engine works in grams, milliliters and counts. The scenarios used 1 oz = 28.35 g, rounded to whole grams, with one cup of dry rice at 185 g.
