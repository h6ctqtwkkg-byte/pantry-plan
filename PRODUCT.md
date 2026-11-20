# Product

<!-- impeccable:product-schema 1 -->

## Platform

ios

## Users

Budget-conscious families, couples, and people cooking for themselves, explicitly broadened by the owner. Their core job is planning dinners around a grocery budget and what is already in the pantry, then getting a shopping list.

## Product Purpose

Pantry Plan connects dinner choices to package-aware grocery requirements. Success means a complete dinner plan with clear budget status and a usable shopping list.

## Positioning

The existing mechanism aggregates dinner ingredients, subtracts pantry quantities once, and buys whole packages. AI can propose changes for shopper review; deterministic app logic owns quantities, prices and totals. Market differentiation remains unvalidated.

## Operating Context

Native iPhone app with Plan, Shop, Pantry and Saved sections. The user chose Walmart as the first store to pursue. Plans support one to seven dinners and one to eight people. The owner tests in an iPhone simulator and may provide Figma screens later.

## Capabilities and Constraints

Preserve swaps and undo, saved weeks, pantry entry, package-aware checklist, price editing, backups, and reviewed AI drafts. Preserve Core/AppModel calculations, storage and user data during this frontend redesign.

Demo prices are fictional. Recorded prices require package size and date; missing prices never mean free. Incomplete totals must say they are incomplete. Walmart is unconnected: approved store access and checkout are not available. Hosted AI is the intended production direction, with keys kept server-side. A user-reported live API test passed; native transport/review was tested with a fictional fixture, not accepted as end-to-end live-provider verification.

November 4 feature extension: explicit AI requests now include recorded pantry amounts with ingredient ids and units. Pantry edits invalidate pending or reviewed drafts. The composer discloses sharing before sending. Store order history means actual retailer orders only, as clarified by the owner. The Orders screen is reachable from Shop and Saved, with a truthful unconnected shipping state and an external Walmart purchase-history link. Future provider list/detail states exist but no live order-history access is established. Orders are never created from checklists or saved plans, and retailer order data is excluded from backups and AI requests. The owner prohibits running the simulator for this continuation; new UI rendering is unverified.

No invented recipe photography, nutrition, allergens, cooking times, guaranteed savings, store availability or endorsement. No paid API calls, public deployment or account submissions in this design scope.

## Brand Commitments

Keep the name Pantry Plan. The owner explicitly requested exploration of a different visual identity; the incumbent green-and-cream styling is not binding. Claude Code implements; Codex coordinates and reviews.

Latest direction: make it recognizably a grocery app, with fruit icons and food-inspired visual details, welcoming households of different sizes. The prior blue timetable choice was superseded by an explicit request to retry Impeccable before native implementation.

## Evidence on Hand

Existing SwiftUI app in ios/PantryPlan, product invariants in CLAUDE.md, and frontend verification in QA-FRONTEND-001.md. The Sunday pilot's 43 dinners, AI-suggested dinners a household saves, and the older planner's seven recipes are unvalidated samples. There are no verified retailer prices or approved retailer integration. Current simulator captures are under .impeccable/review/incumbent/.

## Product Principles

- Make the family dinner plan and budget easy to understand together.
- Explain incomplete or fictional pricing wherever it affects decisions.
- Keep AI proposals reviewable and quantities and totals deterministic.
- Preserve native iPhone navigation, accessibility and familiar controls.
