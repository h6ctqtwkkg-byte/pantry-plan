# Claude Opus prompt for the Pantry Plan remake

Rethink Pantry Plan as an iPhone product for the person who plans dinner on Sunday before the weekly grocery shop. Give the owner a product decision they can act on and a concrete experience they can picture. This round is about the idea and design. Implementation comes after the owner reviews the recommendation.

## What the owner wants

Start with the shopper's dinner budget, number of people, number of dinners, and preferred store. Come up with appealing dinners that collectively fit the budget and share packages where that helps. After the shopper accepts the meals, show the exact products and quantities and offer **Add ingredients to my store cart**. The shopper reviews the result and checks out at the retailer. **Use a shopping list instead** is an intentional choice for in-person shopping.

The first area is Bentonville, Arkansas. Start with Walmart as the example, and consider Harps and ALDI. The owner also likes using a photo of last week's groceries or a receipt. Make that optional, confirm which foods remain, and show one instance where that information changes a dinner suggestion. Comparing stores is useful if it changes a real decision. A shopper who already knows where they're going should be able to finish at that store.

## Work through one Sunday

Use a fictional household of two asking for three dinners at Walmart with **$40 available for dinner groceries**. They confirm they have rice and oil. Choose plausible dinners. Show the products, the package counts, and arithmetic for one accepted plan. Clearly label all invented prices as illustrative. Use the money spent on whole packages this trip, aggregate shared ingredients before rounding, and say how you handle tax, fees, discounts, and groceries already in the cart. Make it clear whether the budget applies to dinner additions or the final checkout charge.

Let the shopper reject one dinner. Show the replacement, the actual change in package counts, and the revised subtotal. Work through a missing or higher store price and a budget too small for any complete plan. Give the shopper a specific choice in each case. Explain what makes next Sunday easier after one meal was skipped or a favorite was discovered.

## Challenge the design

Compare two plausible ways to deliver this same promise. For example, the app might build one complete menu for immediate review, or show a small choice between whole menus that fit the same budget. Pick one, explain the tradeoff, and sketch the iPhone screens in order with the primary button on each. Identify what can disappear from the current app. Consider whether a shopper can reach a useful first plan without photographing food, entering a full pantry, or browsing a recipe catalog.

For the cart step, distinguish a confirmed add to the shopper's existing retailer cart, an assisted handoff that still requires product selection, and a plain shopping list. Explain what the shopper sees if only some products transfer, stock changes, or an interrupted request may already have added items. Keep checkout under the shopper's control. If access to the preferred store is unavailable, make the available action explicit and count it separately in the pilot.

## Evidence and recommendation

The workspace contains an existing SwiftUI app with meal swaps, pantry subtraction, shared ingredient aggregation and whole-package calculations. Sample prices are fictional. The installed app includes an updated dinner layout. The Figma rethink screens use a sample scan and illustrate an earlier list-first flow. The project records a developer Kroger pilot. Production cart and price access for the proposed Bentonville stores is unverified. Check the repository and current primary retailer sources before making integration claims. For each promising route, say which store and fulfillment mode it covers, where prices and availability come from, what access is required, and what has actually been tested.

If you have workspace access, start with the current direction at the top of `PANTRY-PLAN-RETHINK.md`, then inspect `ios/PantryPlan/Core`, `WALMART-FEASIBILITY.md`, and `KROGER-PILOT.md` as needed. The earlier designs are here. [Pantry Plan Figma screens](https://www.figma.com/design/5uk9aO3MvXRHTuHz7YQ3a3?node-id=90-1125)

Return a concise recommendation in plain English with the worked Sunday example, screen flow, and the smallest credible test over two Sundays. Track whether people accept and cook the meals, whether the basket fits the stated budget at retailer review, whether the handoff saves work, and whether they come back. The owner wants a self-serve consumer business and prefers to start without new fixed costs. Say what would justify building the first live integration and what result would make you change the idea.
