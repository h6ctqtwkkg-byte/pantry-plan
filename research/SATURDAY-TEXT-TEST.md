# Saturday text test

Noah found the iPhone pilot confusing ("way too much"). On November 18, 2026 we agreed on a smaller test: one text with a ready week of dinners, one reply, and one Walmart link. There's no app, no AI and no setup questions. The point is to learn whether a household that stops was stopped by the **menu** or by the **handoff**.

This is lighter than [SUNDAY-HOUSEHOLD-PILOT.md](SUNDAY-HOUSEHOLD-PILOT.md): no first visit and no Sparky comparison yet. It reuses that plan's consent wording and household codes.

## Dates

Send the texts on **Saturday, Nov 28** and **Saturday, Dec 5**. The week that starts Saturday, Nov 21 includes Thanksgiving (Nov 26), so its dinners wouldn't be ordinary. Use Nov 21 for Noah's own dry run and the phone check below.

## Before the first Saturday

1. **Phone check (Noah, about 5 minutes).** On your iPhone, while signed in to Walmart, text yourself the first **Add all** link in [the combinations table](#every-combination-of-switches) and tap it once from Messages. Check three things:
   - all 8 items are in the Walmart app's cart, each with quantity 1
   - anything already in your cart is still there
   - what happens if Safari isn't signed in to Walmart

   Then remove the 8 items. If the items don't reach the app's cart, send the item links from the product table instead, and write down what happened.
2. **Price check (each Saturday morning).** Look up the items at Walmart S Walton Blvd (#100). Update the cents in [saturday-text-week.mjs](saturday-text-week.mjs), then run:

   ```bash
   node research/saturday-text-week.mjs "$PWD"
   ```

   Run it from the project folder and add the household size at the end for anyone other than two people. Paste the new subtotal and link into the texts. If an item isn't available for pickup, use the nearest size or brand and say so in text 2. If you can't price an item, list it as "not priced" and leave it out of the subtotal. Never count it as $0.
3. **Households.** Noah plus four households that already order Walmart pickup at #100 and cook at least three dinners a week. Use the codes H1 to H5, and read the consent line from the pilot plan. Collect no account details, screenshots, receipts or payment information.

## The texts

**1. Saturday morning: the week**

> This week's dinners for 2:
> 1. Beef tacos (or burrito bowls)
> 2. Spaghetti with meat sauce (or beef & bean chili)
> 3. Black bean & cheese quesadillas (or egg & cheese breakfast burritos)
>
> About $17.27 in groceries at Walmart S Walton Blvd, prices checked this morning. Rice and oil from home.
> Reply YES, or the number of any dinner to switch it. Or just tell me what to change.

Use the household size you already know from inviting them. If you don't know it, send "for 2" and let them correct it.

**2. After YES: the handoff.** Send the **Add all** link from the combinations table that matches their reply, and change the list line to match.

> Tap once to add these to your Walmart cart: [link]
> Best added to your usual order. On its own it's under Walmart's $35 pickup minimum ($6.99 fee when I checked).
> If any of these were already in your cart, Walmart adds more on top, so give the cart a quick look.
> The list: ground beef 1 lb, flour tortillas 10 ct, taco seasoning, shredded cheese 8 oz, salsa 16 oz, spaghetti 16 oz, pasta sauce 24 oz, black beans 15 oz.

**3. Next day, to everyone who said YES**

> Did the groceries get ordered? Reply Y, or what got in the way: 1 the link didn't work, 2 I shop in the store, 3 I forgot, 4 the price or the fee.

**4. Friday evening**

> Which dinners did you make? Reply the numbers, like 1 3, or none.

**Second Saturday.** Keep any dinner they made and liked, add at most one new dinner, and leave out anything they turned down. Don't ask anything new.

## Rules for whoever sends them

- Ask nothing before the first menu.
- If they reply in their own words, send one rebuilt week around the dinner they keep. For example, "keep taco night, no pasta" becomes tacos, chili and quesadillas for $15.65.
- Write every edit in the log and never ask about it again.
- Don't nudge after silence. Just record it.
- Send each link once. Tapping it twice doubles the quantities.
- Never sign in to anyone's account or handle their payment.

## Fix the handoff by answer

| Reply to text 3 | What to do next week |
| --- | --- |
| 1, the link didn't work | Ask where it opened, then send the item links from the product table. |
| 2, I shop in the store | Send the list grouped by section (below). |
| 3, I forgot | Send the link again on the day they say they shop. |
| 4, the price or the fee | If they had no other groceries to order, the $6.99 fee makes a dinner-only pickup a poor deal. Offer the in-store list, and show the subtotal against their own cap if they gave one. |

**In-store list, default week:**
- **Meat:** ground beef 1 lb roll.
- **Dairy:** Fiesta blend shredded cheese 8 oz.
- **Tortillas:** medium soft taco flour tortillas, 10 ct.
- **Canned and dry:** black beans 15 oz, traditional pasta sauce 24 oz, spaghetti 16 oz, taco seasoning 1 oz.
- **Salsa:** thick and chunky medium, 16 oz.

## What it decides

Tally after the Friday reply on Dec 11, counting everyone who started, including dropouts.

- **They said YES, then didn't order.** The handoff failed. Fix it first.
- **They edited or went quiet before YES.** The menu failed. Start from a dinner they already make, add at most one new dinner, keep the ready alternatives, and remember edits.
- **Most made fewer than two of the three, or nobody asked for a third week.** Stop building the app.
- **Most sent their own dinners instead.** The product is shopping for their usual dinners.
- **Most first replies were about money.** The budget leads the next version.

## Log

Write one row per household per week, and use a dash for no answer.

| Code · week | Reply to 1 | Rebuilt? | Remember | Reply to 3 | Dinners made | Asked for next week? |
| --- | --- | --- | --- | --- | --- | --- |
| | | | | | | |

## The week's products (checked Nov 18, 2026)

Prices come from walmart.com search results in a guest session whose store was Bentonville S Walton Blvd Supercenter (#100, 406 S Walton Blvd). I picked the plain, most-bought version of each item. Cheaper lookalikes exist, such as a Marketside grass-fed 1 lb for $6.26 and some $1.97 pasta sauces.

| Grocery | Walmart product | Size | Price | Item link |
| --- | --- | --- | ---: | --- |
| Ground beef | 80% Lean / 20% Fat Ground Beef Chuck, Roll | 1 lb | $6.43 | [15136791](https://www.walmart.com/ip/15136791) |
| Flour tortillas | Great Value Medium Soft Taco Flour Tortillas | 10 ct | $1.98 | [953466267](https://www.walmart.com/ip/953466267) |
| Taco seasoning | Great Value Taco Seasoning Mix, Original | 1 oz | $0.50 | [379517847](https://www.walmart.com/ip/379517847) |
| Shredded cheese | Great Value Fiesta Blend Finely Shredded Cheese | 8 oz | $1.97 | [10452562](https://www.walmart.com/ip/10452562) |
| Salsa | Great Value Thick and Chunky Salsa, Medium | 16 oz | $1.97 | [3562572626](https://www.walmart.com/ip/3562572626) |
| Spaghetti | Great Value Spaghetti | 16 oz | $1.36 | [10534115](https://www.walmart.com/ip/10534115) |
| Pasta sauce | Great Value Traditional Pasta Sauce | 24 oz | $2.14 | [19758051](https://www.walmart.com/ip/19758051) |
| Black beans | Great Value Black Beans | 15 oz | $0.92 | [10534038](https://www.walmart.com/ip/10534038) |
| Diced tomatoes (chili) | Great Value Petite Diced Tomatoes | 14.5 oz | $0.96 | [10416105](https://www.walmart.com/ip/10416105) |
| Eggs (breakfast burritos) | Great Value Large White Eggs | 6 ct | $0.96 | [172144435](https://www.walmart.com/ip/172144435) |

**What each dinner uses for two people.** These are sample amounts, not kitchen-tested, and come with no nutrition or allergen claims.
- **Beef tacos:** 8 oz beef, 6 tortillas, half a seasoning packet, 2 oz cheese, 4 oz salsa.
- **Spaghetti with meat sauce:** 8 oz beef, 8 oz spaghetti, 12 oz sauce, about 2 oz cheese.
- **Black bean & cheese quesadillas:** 4 tortillas, half a can of beans, 3.5 oz cheese, about 2.5 oz salsa.
- **Burrito bowls:** 8 oz beef, half a can of beans, 2 oz cheese, 4 oz salsa, half a seasoning packet, ¾ cup dry rice.
- **Beef & bean chili:** 8 oz beef, 1 can of beans, 1 can of tomatoes, half a seasoning packet, about 2 oz cheese.
- **Egg & cheese breakfast burritos:** 6 eggs, 4 tortillas, 2 oz cheese, about 3.5 oz salsa.

The project's engine combines the three dinners before rounding up to whole packages. The default week needs 8 packages for **$17.27**. Bought one dinner at a time, the same dinners would cost **$31.59**. The beef, tortillas, cheese and salsa each cover two or three dinners.

### Every combination of switches

| Dinners | Items / packs | Subtotal | One link |
| --- | --- | ---: | --- |
| Beef tacos · Spaghetti with meat sauce · Black bean & cheese quesadillas | 8 / 8 | $17.27 | [Add all](https://affil.walmart.com/cart/addToCart?items=10534038%7C1,953466267%7C1,15136791%7C1,19758051%7C1,3562572626%7C1,10452562%7C1,10534115%7C1,379517847%7C1) |
| Beef tacos · Spaghetti with meat sauce · Egg & cheese breakfast burritos | 8 / 8 | $17.31 | [Add all](https://affil.walmart.com/cart/addToCart?items=172144435%7C1,953466267%7C1,15136791%7C1,19758051%7C1,3562572626%7C1,10452562%7C1,10534115%7C1,379517847%7C1) |
| Beef tacos · Beef & bean chili · Black bean & cheese quesadillas | 7 / 8 | $15.65 | [Add all](https://affil.walmart.com/cart/addToCart?items=10534038%7C2,953466267%7C1,15136791%7C1,10416105%7C1,3562572626%7C1,10452562%7C1,379517847%7C1) |
| Beef tacos · Beef & bean chili · Egg & cheese breakfast burritos | 8 / 8 | $15.69 | [Add all](https://affil.walmart.com/cart/addToCart?items=10534038%7C1,172144435%7C1,953466267%7C1,15136791%7C1,10416105%7C1,3562572626%7C1,10452562%7C1,379517847%7C1) |
| Beef & bean burrito bowls · Spaghetti with meat sauce · Black bean & cheese quesadillas | 8 / 8 | $17.27 | [Add all](https://affil.walmart.com/cart/addToCart?items=10534038%7C1,953466267%7C1,15136791%7C1,19758051%7C1,3562572626%7C1,10452562%7C1,10534115%7C1,379517847%7C1) |
| Beef & bean burrito bowls · Spaghetti with meat sauce · Egg & cheese breakfast burritos | 9 / 9 | $18.23 | [Add all](https://affil.walmart.com/cart/addToCart?items=10534038%7C1,172144435%7C1,953466267%7C1,15136791%7C1,19758051%7C1,3562572626%7C1,10452562%7C1,10534115%7C1,379517847%7C1) |
| Beef & bean burrito bowls · Beef & bean chili · Black bean & cheese quesadillas | 7 / 8 | $15.65 | [Add all](https://affil.walmart.com/cart/addToCart?items=10534038%7C2,953466267%7C1,15136791%7C1,10416105%7C1,3562572626%7C1,10452562%7C1,379517847%7C1) |
| Beef & bean burrito bowls · Beef & bean chili · Egg & cheese breakfast burritos | 8 / 9 | $16.61 | [Add all](https://affil.walmart.com/cart/addToCart?items=10534038%7C2,172144435%7C1,953466267%7C1,15136791%7C1,10416105%7C1,3562572626%7C1,10452562%7C1,379517847%7C1) |

For a household of four, the default week comes to 11 packages for $27.65 at the same prices.

## The one-link check (Nov 18, guest session)

This ran in a desktop guest session in Claude's built-in browser, not in anyone's account. The link format is `affil.walmart.com/cart/addToCart?items=ITEM%7CQTY,ITEM%7CQTY`. Walmart's affiliate Product Lookup docs show the one-item form. Several items with quantities wasn't documented, so I tested it.

- **Complete.** The "keep taco night, no pasta" link (7 items, 2 cans of black beans) arrived whole with the right quantities. The cart subtotal was $15.65, the same as the engine.
- **Adds without replacing.** A second link added spaghetti and left everything else in place. Opening a 2-cans-of-beans link again raised the beans from 2 to 4.
- **Fees.** The cart showed "Below $35 order minimum fee $6.99", with taxes calculated at checkout.
- **Cleanup.** I removed every item, and the guest cart is empty.
- **Not tested.** An iPhone, the Walmart app, a signed-in account (that's the phone check), and pasta sauce and eggs, which were never in a tested link.

No affiliate account, API key or Walmart sign-in was used.

**Which app a tap opens (checked Nov 18).** Apple's copy of Walmart's app-link file has no entry for `affil.walmart.com`. On an iPhone, tapping the links above opens Safari, so the groceries land in Safari's Walmart cart, which is the app's cart only if Safari is signed in to Walmart. The same path on `www.walmart.com` is claimed by the Walmart app, so tapping `https://www.walmart.com/affil/cart/addToCart?items=…` should open the Walmart app instead. Whether the app then adds the whole list is still untested.

**iPhone check from Messages (Nov 18): it works.** On Noah's iPhone, tapping the `www.walmart.com/affil/cart/addToCart` default-week link in a text opened the signed-in Walmart app directly. All 8 groceries were added at quantity 1, the 5 items already in the cart stayed, and the cart showed 13 items with a pickup subtotal of $17.27. The app noted that the store wasn't Noah's preferred one and then used the preferred pickup store, so the prices the shopper sees come from their own store. **Send households the `www.walmart.com/affil/cart/addToCart?items=…` form of each link** (swap the host in the combinations table). Pantry Plan's Groceries screen now has a **Send to Walmart cart** button that opens this link in the Walmart app only.

**iPhone check in Edge (Nov 18).** On Noah's iPhone, the `www.walmart.com` default-week link, typed into Microsoft Edge, added all 8 groceries at quantity 1. It showed Pickup at the S Walton Blvd store, $17.27 plus the $6.99 below-$35 fee, for $24.26. Edge wasn't signed in to Walmart, so the items went to a guest cart in Edge, not to the account the Walmart app uses. The app's cart kept its existing 5 items. **A shopper who isn't signed in to Walmart in the browser that opens the link won't see the groceries in their Walmart app.** Text 2 should say "sign in to Walmart if it asks" until a tap from Messages into the Walmart app is tested. The 8 test items are still in that Edge guest cart. They aren't tied to any account and won't be bought unless someone signs in and checks out.
