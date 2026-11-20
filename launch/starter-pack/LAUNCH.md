# Pantry Plan Dinner Starter Pack

The PDF, store cover, recipe preview, and listing copy are ready for the household trial. The price is $9 USD. Kitchen and receipt checks, storefront setup, and sales are pending.

## Shop and cook

1. Use the [starter pack](../../output/pdf/Pantry%20Plan%20Dinner%20Starter%20Pack.pdf) for two ordinary grocery trips. Start with what’s already at home. Check the package size and quantity for every grocery you buy against the list and save the receipt. Use your usual shop and record any added cash spending separately.
2. Cook each dinner for two from the PDF. Mark any missing ingredient, unclear step, awkward quantity, or portion that felt too small or too large. For week 2, check that the ingredients set aside in week 1 are still usable and cover the listed amounts.
3. Update [menu.json](menu.json) with any corrections. Run `python3 launch/starter-pack/build.py` from the project root with ReportLab and Poppler installed on the Mac. It rebuilds the PDF and both preview images from the same menu.

| Dinner | Cooked | What to fix |
| --- | --- | --- |
| Chicken & black bean rice bowls | [ ] | |
| Black bean & cheddar quesadillas | [ ] | |
| Egg fried rice with vegetables | [ ] | |
| Turkey marinara penne | [ ] | |
| Turkey & kidney bean chili | [ ] | |
| Egg & salsa wraps | [ ] | |

## Listing copy

**Pantry Plan Dinner Starter Pack**

**$9 USD · One-time purchase · PDF download**

Plan three dinners for two this week and three more next week. Start with what’s already in the pantry, shop with a list that shows how many packages to buy, and set aside part of this week’s groceries for next week.

- Six recipe cards, including chicken and black bean rice bowls, turkey marinara penne, and egg and salsa wraps.
- Two printable shopping lists with the amount you need, the package count, and a place to write your grocery budget and subtotal.
- A pantry check and tips for storing and using the ingredients you have left.

Open the nine-page PDF on your phone or print the pages you’ll use. The lists use common U.S. package sizes. Check the sizes and prices at your store.

## Set up the store after the trial

1. Sign in to Payhip on the Free Forever plan and connect the seller’s Stripe account. Choose **Add new product → Digital Product**. Use the title and description above, set a $9 USD fixed price, and add the finished PDF as the download. Use [storefront-cover.png](storefront-cover.png) first and [sample-recipe.png](sample-recipe.png) second in the product images. [Payhip setup](https://help.payhip.com/article/59-adding-a-digital-product) · [Stripe connection](https://help.payhip.com/article/65-connecting-your-stripe-account)
2. Use **Unlisted** for the first group. With a private one-use 100% coupon, verify the price, preview, receipt, and PDF download on a phone. Remove the coupon after the check. This verifies delivery without spending cash. Stripe processes the first actual card payment when a customer buys. [Payhip checkout testing](https://help.payhip.com/article/107-testing-checkout-flow)
3. Share the purchase link with interested households once the files and checkout are verified. Count the first five completed, unrefunded $9 orders. Ask buyers after two weeks which dinners they cooked and whether they used both lists. Track paid orders separately from trial downloads.

| Pilot measure | Current value |
| --- | ---: |
| Full-price sales | 0 |
| Net proceeds received | $0.00 |
| Refunds and dispute costs | $0.00 |
| Added project spending | $0.00 |
| Estimated proceeds after fees at five unrefunded sales | $39.95 |

Keep the [launch budget](../../PANTRY-PLAN-LAUNCH-ECONOMICS.md) at $0 upfront. Use actual fees, refunds, spending, and payouts to calculate cash after expenses. The pilot tests demand for the dinner pack. Interest in paid app features needs its own test.
