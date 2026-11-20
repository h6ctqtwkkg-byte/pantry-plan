# Actual order history — access checkpoint, November 4, 2026

The owner explicitly chose **only actual store orders**, not shopping trips saved from Pantry Plan checklists. No checklist archival or persistent-history schema migration ships. Current shipping order provider is nil, and the Orders page clearly says it is unconnected.

## What was verified

- Walmart's official [Track Your Order](https://www.walmart.com/help/article/track-your-order/143cf6e1d8cb48e6a1ed840409881235) directs shoppers to their account's Purchase History.
- The official [Reorder](https://www.walmart.com/help/article/reorder/8c2a6854a3e9428faa93836347c46dd2) page links Purchase History to [walmart.com/orders](https://www.walmart.com/orders). That exact external destination is used by the app; it is not an API or a Pantry Plan account connection.
- Public documentation research did not establish a supported customer-authorized purchase-history API for this app. This is an unresolved access question, not proof that Walmart has no private capability. The OPD/product/cart path previously documented in WALMART-FEASIBILITY.md must not be assumed to include consumer orders.
- The separate Walmart I/O fulfillment documentation found in research is explicitly for [sellers submitting fulfillment requests](https://www.walmart.io/docs/fulfillment/v1/create-fulfillment-request), not access to a shopper's existing Walmart purchases. It is not used here.

Signup is deferred because the owner reports a school-network block. No network controls were changed, no account/application submitted, and no cookies, passwords, receipt inbox or retailer order records were accessed.

## Remaining integration requirements

Confirm a supported retailer endpoint and permission to show a signed-in shopper's past orders; determine shopper authorization, scopes, account identity, refresh/revocation, pagination, available status/quantity/total fields, currency, retention and attribution. Ask the added question in the UNSENT WALMART-APPLICATION-DRAFT.md. Do not implement a reverse-engineered cookie scraper or treat seller-management APIs as customer order access.

The native `OrderHistoryProvider` is an internal normalized adapter boundary, not an implemented Walmart API contract. A future approved adapter must authenticate and scope responses to the shopper, map actual retailer statuses without guessing, bound network bodies/timeouts, honor cancellation and handle revoked sessions. No such adapter or auth flow currently ships.

The current screen/model supports latest/previous records, read-only item details, source-reported USD totals, explicit unavailable amounts, empty/loading/error/unconnected states and a partial-history indicator. Test providers must identify their data as fictional fixtures. Orders stay in memory, never enter the local plan backup or AI context, and clearing local data disconnects the in-memory provider. These are preparation and tested state handling, not real integration acceptance.
