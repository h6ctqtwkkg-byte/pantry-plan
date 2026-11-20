# QA-001 — local prototype acceptance

Reviewed by Codex on November 1, 2026. Implementation by Claude, directed and reviewed through the existing project chat.

**Accepted as a local sample-data usability prototype.** This does not establish demand, revenue, savings, nutritional adequacy, real inventory, or real-price accuracy. It is not yet an installable PWA or an App Store release.

## Independent checks

- Read the delivered calculation engine, selection/history helpers, UI, local server, sample data, tests, and documentation.
- Ran `npm test` locally: **28 passed, 0 failed**. Claude also re-ran the same suite after its targeted UI/documentation changes.
- Ran **500 seeded generated basket scenarios**, using an iterative package-count oracle plus checks of purchased-cost reconciliation, missing-price budget verdicts, recipe-order invariance, complete pantry coverage, and input immutability. Reproducible with `node scripts/qa-generated.js` (seed 21837).
- The preview returned HTTP 200 from a server bound to `127.0.0.1`.
- Manually reviewed Chrome guest mode at **375×812**. Invalid fractional meal counts and pantry quantities were rejected rather than silently rounded. The setup, meal selection, basket, and checklist were usable in this viewport.
- With a $40 sample budget, the default recipe selection showed **$28.07 known items** and an unknown total due to missing seasoning price. Swapping chili for lentil soup produced **$18.10**, with **$21.90 remaining**. Undo restored the previous basket. A checklist tick survived reload.

## Findings corrected by Claude

1. Basket text initially called the required ingredient amount the quantity to buy, even when a larger package was purchased. It now shows the actual purchased quantity: salsa **454 g bought / 250 g needed / 204 g remaining**, and onions **3 bought / 1 needed / 2 remaining**. Verified in the corrected browser UI.
2. A missing-price overrun message now says the final total **may** be higher rather than asserting it must be larger. Verified in delivered source; Claude checked the sample $20 budget state.
3. README now correctly explains that the loopback preview is for this computer and cannot be reached by a separate phone. Verified in the delivered README.

## Practical limits

- Prices, package sizes, and recipes are fictional samples. Recipes are not cooking instructions or vetted nutritional plans.
- Meal selection is manual, serving counts are fixed, and the demo does not yet generate an optimized plan automatically.
- State is stored in the current browser; a new shopping week has no separate history.
- Browser emulation is not a physical-phone test. This was not a full accessibility or security audit.
- Retailer credentials, production integrations, payments, public hosting, and native applications were not configured.

## Run locally

From this project directory, run `npm start`, then open `http://127.0.0.1:5173/` on the same computer. No dependency installation is needed. Stop the server with Ctrl+C.

## Next milestone

The user selected **Walmart** for the first real-price investigation. Verify official consumer grocery data access before building that integration. Price accuracy, observed shopping use, second-week return, and willingness to pay require separate evidence.
