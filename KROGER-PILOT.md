# Local store pilot

## November 26 store decision

Use the existing Walmart handoff to observe one real trip with the pilot household. The app sends matched dinner packages to the shopper’s cart for review. Current store price, availability and pickup substitutions remain a separate observation.

Kroger is the first live-quote candidate if the pilot households shop there and developer access is approved. Choose a single location and one real dinner basket. For each ingredient record the chosen store, product or UPC, unit, package quantity, required pack count, price and quote time, and any mismatch after the shopper opens the cart. Label missing prices and unmatched pack sizes. Compare the exact same dinner groceries before tax and fees, without checking out during the test. Continue with manual receipt prices if a live quote cannot be verified.

In the iPhone app, open **Shopping List → Shop a local store**. Choose Kroger, Walmart, Sam’s Club, or Harps to open its store finder or shopping page. The storefront links work separately from the grocery checklist.

## Run one Kroger pickup trial

1. Register Pantry Plan as an application with [Kroger Developers](https://developer.kroger.com/). Enable the public Products and Cart scopes (`product.compact` and `cart.basic:write`). Register `http://localhost:8787/v1/kroger/callback` as the redirect URI for this Mac-only trial. Confirm that Kroger accepts that callback when registering.
2. From the project folder, start the gateway in a local Terminal. The commands below prompt for the credentials without putting them in source, command history, or chat. They use the Mac’s default zsh. Press Control-C to stop the gateway when you’re done.

   ```zsh
   (
     read -rs 'PANTRY_KROGER_CLIENT_ID?Kroger client ID: '; printf '\n'
     read -rs 'PANTRY_KROGER_CLIENT_SECRET?Kroger client secret: '; printf '\n'
     export PANTRY_KROGER_CLIENT_ID PANTRY_KROGER_CLIENT_SECRET
     PANTRY_GATEWAY_HOST=127.0.0.1 PANTRY_GATEWAY_PORT=8787 node gateway/main.js
   )
   ```

3. Open the Debug app in the iPhone simulator. Make a three-dinner plan. From **Shopping List → Shop a local store → Kroger → Review a Kroger pickup cart**, enter your ZIP and choose one location. Tap **Suggest products** and review the product names, sizes, pack counts and estimate together. Tap a row to change a product or fill an unmatched grocery. Accept the suggestions before signing in.
4. Choose **Sign in at Kroger**. Finish sign-in in the browser, then return to the app and confirm **Add reviewed groceries**. Open your Kroger cart and compare the UPCs or exact products, pack counts, pickup location, and subtotal. Kroger’s cart endpoint adds items to the shopper’s account and does not set the pickup store. Choose the same store in Kroger. Stop at cart review for the trial.

The pilot covers dinner groceries for pickup at Kroger-banner locations. Extra groceries remain on the checklist. The store estimate is separate from the planner’s demo or recorded prices. The gateway keeps OAuth tokens in memory, and the review expires after five minutes. A failed or interrupted cart write may have reached Kroger. Check the cart before trying again.

A real run needs developer credentials, a registered callback, and a shopper sign-in. The loopback gateway is for the simulator and does not serve a physical phone. Walmart, Sam’s Club, and Harps use storefront links while cart access is pending.

[Kroger public API setup](https://www.postman.com/kroger/the-kroger-co-s-public-workspace/collection/ki6utqb/kroger-public-apis) · [Product and cart reference](https://www.postman.com/kroger/the-kroger-co-s-public-workspace/documentation/ki6utqb/kroger-public-apis)
