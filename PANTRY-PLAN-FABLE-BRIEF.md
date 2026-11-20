# Pantry Plan design study for Claude Fable 5.2

Work in the existing Pantry Plan project at `/Users/nbrew/Documents/ChatGPT/Pantry Plan`. Act as a senior product designer and usability researcher for a native iPhone grocery planning app. Complete all nine workstreams below as one connected study. Challenge our assumptions and recommend a direction we can test with households.

The central question is whether someone can go from “What are we eating this week?” to a grocery list they trust, shop it at their usual store, and cook the meals. Start with a busy shopper planning three weeknight dinners on a budget. Treat this as a starting hypothesis. Consider how the same flow works for someone cooking for one and a household with changing needs. Pantry Plan’s distinctive behavior is that it combines ingredient needs across dinners, subtracts pantry stock, and rounds the remainder up to whole packages.

## Establish the baseline

- Read `CLAUDE.md` and `HANDOFF.md` for project context, then reconcile `PRODUCT.md`, `DESIGN.md`, `FLOW-006.md`, `HOUSEHOLD-TRIAL.md`, `KROGER-PILOT.md`, and `evaluation/README.md` with the current SwiftUI source. Some of the docs describe earlier versions. Use the current source for behavior and date any visual evidence.
- Start in `ios/PantryPlan/Views/` with the dinner plan, shopping list and pantry, dinner details, local stores, AI draft, and saved week flows. Consult `App/AppModel.swift` and the relevant `Core/` files where the screen alone cannot explain a state or calculation. The iPhone app is the focus of the study.
- Compare the November 10 app captures in `captures/2026-11-10/` with the editable Figma designs. The Figma file is [Pantry Plan iPhone Screens](https://www.figma.com/design/5uk9aO3MvXRHTuHz7YQ3a3?node-id=26-655). The [Kroger basket review](https://www.figma.com/design/5uk9aO3MvXRHTuHz7YQ3a3?node-id=25-509) is a visual reference the owner liked. The archive contains screenshots of the app. Review the editable page if your Figma connection permits it, and state what you actually inspected.
- For every important finding, cite a source file and line, capture filename, Figma frame, primary external source, or provided trial note. Distinguish verified behavior, your walkthrough, design hypotheses, and observations from real shoppers. Source inspection can establish what a control does. It cannot establish whether shoppers discover or understand it.
- Keep this a research, design, and prototype pass. Preserve source code, stored household data, current Figma screens, and original captures. Use existing captures and synthetic examples. Leave the simulator and local gateways off. Use this Claude session for the study. Keep the in-app Haiku connection and any retailer credentials outside the exercise. Any prototype belongs on a separate Figma page.

## 1. Identify the initial audience and the reason to switch

Compare a busy household shopper, someone cooking for one, and someone coordinating meals for a family. Describe where and when each plans, shops, and cooks. Identify the highest frequency problem Pantry Plan could solve better than their existing notes, recipes, and store app. Write a concrete job statement, the trigger that brings them in, the outcome they care about, and the friction that would make them quit. Propose an initial audience and say what evidence would make us pick another one. Use existing interviews or trial notes only where the repo actually has them. Draft a short discussion guide for learning how people plan a real week today.

## 2. Walk the full week from a fresh start

Trace two journeys from the current app. First, plan three dinners for two people with a $60 dinner grocery budget, swap a dinner, mark rice as available, add an unpriced extra, shop the list, and find the cooking steps. Second, save the plan and reuse it a week later for four people with different pantry stock and a changed price. Verify what happens to shopping checks, saved prices, and the budget when the plan changes.

For each step, record the user’s question, what the screen communicates, the expected action, and the likely failure or recovery. Point out the first places a first-time shopper could stall and the most damaging mistakes a returning shopper could make. Include examples of stale plans, invalid pantry amounts, an all-covered pantry, and an interrupted trip when those states affect the journey. Use the existing household trial guide as the starting point for a runnable research script.

## 3. Compare two ways to get to a useful plan

Develop two materially different approaches using the same household and dinner examples. One starts with a usable dinner plan the shopper can edit. The other asks for the smallest useful setup before showing a plan. Show the first viewport, navigation, editable defaults, where pantry checks belong, and the action that moves into shopping. Explain which decisions can wait and which defaults would create rework or surprise. Evaluate both designs against time to reach a usable list, number of decisions, understanding of the budget, and ease of changing one dinner. Recommend which one to test first and explain what could reverse the decision.

## 4. Make quantities, estimates, and budget states understandable

Map recipe quantity, pantry quantity, amount to buy, package size, and price per pack into language a shopper can understand. Use a concrete example such as half a can of beans needed and one can to buy, then show what happens if another dinner uses the rest. Include an item where the shelf pack differs from the assumption. Show the information visible at a glance and the details someone can open to verify the math.

Design sample prices, shopper-recorded prices, unknown prices, partial totals, and store quotes as distinct cases. Include a plan that exceeds budget and an unpriced extra. Explain which items are included in a displayed total and which changes could move it. Preserve the app’s aggregation and package rounding, and show why an unpriced item cannot be interpreted as free. Propose exact UI copy for at least three states that are easy to misread.

## 5. Design for a shopper standing in the aisle

Treat the shopping list as the main working screen. Explore scanning by aisle, large check targets, undo, opening item details, adding an extra, resuming after an interruption, and finding only the items left to buy. Trace a pack size change and a dinner swap after some items are checked. Define which checks carry forward and how the app explains changed quantities. Show how the flow behaves with poor reception, larger text, and VoiceOver. Identify specific controls to test and their expected reading order. Use actual device test evidence only if supplied.

## 6. Design a clear handoff to local stores

Use the current repo and dated primary retailer documentation to distinguish a storefront link, a product match, a reviewed basket, a cart write, and an actual order. Map the current experience at Kroger, Walmart, Sam’s Club, and Harps. The repo describes a Kroger development pilot that needs credentials and a supported setup. Verify its actual boundaries before treating any functionality as available to shoppers. Keep store access, checkout, taxes, fees, substitutions, membership prices, and order history honest. Do not sign in, submit a registration, or place orders during the study.

Use the sample Kroger review to design a recoverable unmatched item case. The shopper needs 500 g of white rice and has to choose between one larger bag and two smaller bags. Show how pack count and estimate change, what happens to items outside the handoff, and what the shopper should expect after continuing. Include a clear path for changing store, a stale quote, unavailable results, and an uncertain cart submission. Consider whether a bulk pack at Sam’s Club changes what we should highlight. Rank the handoff improvements that add value even before more retailer access is approved.

## 7. Make the meals worth repeating

Audit at least three existing starter dinners for ingredient clarity, plausible portions, cooking steps, expected leftovers, and what happens when servings change. Record issues the source or captures establish, and list what a real cooking trial needs to verify. Design the short path from a checked shopping list to cooking the first dinner. Show what a saved week keeps and what gets recalculated when the shopper uses it again. Identify the smallest recipe and repeat-week improvements likely to make this habit stick. Avoid unverified cooking times, nutrition, allergen, or savings claims.

## 8. Give AI narrow jobs the shopper can review

Design the entry and review for “Use up these carrots” and “Swap the dinner that takes longest.” For each, specify what inputs the app actually has, what it would need to ask, and how a shopper sees changed dinners, quantities, and estimates before applying anything. Audit whether recipe timing and pantry amounts are actually available for each request. Let the existing deterministic logic own quantities and prices. Cover disconnected, failed, invalid, and stale draft states. Evaluate whether AI saves enough work to deserve a primary entry or should appear when the user is making a specific change. Keep ordinary planning and shopping usable with AI disconnected.

## 9. Translate the findings into editable Figma flows and a test

Examine publicly observable examples from Instagram for visual hierarchy, Uber for clear next steps and status, and DoorDash for basket review. Cite examples and dates. Explain the interaction lesson from each and where copying it would hurt a grocery planner. Keep Pantry Plan’s name and existing navy and oat direction, with no green. Use hierarchy, spacing, and interaction to make the new flow feel more current. Show the key light and dark states and use native iPhone affordances.

If Figma editing is available, create a separate study page in the existing file with editable text, layout, and components. Prototype the main journey from first plan through the aisle checklist and a local basket review. Include both first-run options, a price or pack explanation, an unmatched product choice, and the ready-to-continue state. Link the core taps so someone can try it. Keep the existing designs and screenshot archive intact. If the connector is unavailable, deliver a frame-by-frame blueprint with screen copy, states, reusable components, and tap destinations that Codex can turn into editable Figma layers. A screenshot can inform the work. Every proposed UI element should be independently editable in the prototype.

Prepare a short moderated test for a few households using neutral tasks and observable pass criteria. Ask them to create a plan, explain the estimate, find and check a grocery, recover from a package mismatch, and tell us what will happen when they hand off to a store. Measure task completion without help, hesitation and backtracking, and whether they correctly understand what they need to buy and what is included in the total. Add a later follow-up for whether they cooked a dinner or reused the plan. Run only the research you can actually do with available evidence, and identify the steps that need real shoppers, a kitchen trial, a device, or live retailer access.

## Deliverables

Write `PANTRY-PLAN-DESIGN-STUDY.md` in the project. Give all nine workstreams concrete findings or design proposals. Include:

1. A concise product recommendation with the top three design decisions, what supports each, and the strongest reason each might be wrong.
2. A current journey map and a prioritized evidence table. For each issue include the trigger, user consequence, evidence, proposed change, and how to test it.
3. Two comparable first-run flows and the recommended end-to-end flow, with screen copy and meaningful states. Link the editable Figma study if you created it, or include the editable prototype blueprint.
4. A short usability test script, a cooking and receipt comparison plan, and a scorecard with proposed criteria for deciding if the core experience is ready for a household trial. Label every target as proposed until measured.
5. A backlog ordered by shopper impact and dependency. Put trial blockers first, then the next build and work that can wait. Flag unresolved questions and assign the smallest experiment that could answer each.

Close your response with the most important recommendation, what you verified, the report path and any prototype link, and the concrete decisions you want us to make next.
