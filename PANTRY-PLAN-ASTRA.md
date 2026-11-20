# Pantry Plan product rethink

## Assignment for Astra on Ultra

Rethink Pantry Plan from first principles. The owner first wanted to remake the iPhone dinner-to-shopping flow, then widened the question to whether the whole app idea is right. Decide whose recurring problem is worth solving, what the product should do for them, and what evidence would justify building it. Treat the current iPhone app, web planner, and dinner pack as assets and evidence. The first customer, product promise, platform, workflow, price, and role of AI are open decisions.

The owner's original business goal was self-serve consumer revenue without relying on sales conversations. They have heard qualitative interest from people they spoke to. The project records no completed household trial, repeat usage, or paid demand. The previous launch plan assumed no new fixed spending, which is a useful baseline for comparing experiments.

## What exists

- The native SwiftUI app and browser planner turn dinner plans into grocery lists. The core combines ingredients across dinners, subtracts pantry amounts, and calculates how many whole packages to buy. The native flow includes swaps, shopping progress, manual shelf prices, some cooking steps, and saved weeks. It can run locally without retailer access or AI. Start with [PRODUCT.md](PRODUCT.md) and [the trial build record](PANTRY-PLAN-TRIAL-BUILD-PLAN.md).
- The strongest candidate mechanism is the bridge between what a recipe needs and what someone actually buys. Its value to shoppers remains a hypothesis. Manual pantry and price entry impose work. The sample estimates use fictional prices. Unknown prices stay unknown. Walmart pricing and checkout are unconnected in the current product, and the Kroger integration is a developer pilot. [Design study](PANTRY-PLAN-DESIGN-STUDY.md) · [Kroger pilot](KROGER-PILOT.md)
- The two-week Dinner Starter Pack for households cooking for two has a finished PDF and listing material. The kitchen and receipt checks are pending. The proposed $9 offer and first five sales are a test price and target. The project has yet to establish checkout or record sales. [Starter Pack launch notes](launch/starter-pack/LAUNCH.md) · [Launch economics](PANTRY-PLAN-LAUNCH-ECONOMICS.md)
- A narrower remake started just before the scope changed. [PlanView.swift](ios/PantryPlan/Views/PlanView.swift) contains a partial draft that puts meals before the budget and pins the shopping-list action at standard text sizes. The shopping-side changes and verification were interrupted. Use it as a sketch of one possible flow. This workspace has no Git commits, so preserve existing files and identify the draft explicitly if proposing to replace it.

## Questions to resolve

1. Which specific household feels the problem often enough to change behavior? Describe one ordinary shopping week, what they do today, and the point where their workaround breaks down. Compare doing nothing and a few actual substitutes. Verify current competitor or retailer claims when they matter and cite the sources.
2. Develop three distinct directions. Include the strongest focused use of the existing planner, a different starting point for the same household problem, and a low-cost option that can test whether an app is needed at all. Generate alternatives around the user’s job and behavior. Compare repeat value, data-entry burden, trust, distribution, willingness to pay, and dependence on retailer or AI access.
3. Recommend one direction, or recommend stopping if the evidence warrants it. Say what advantage survives if live prices and checkout are unavailable. Explain what would bring the household back next week and what evidence could reverse the decision. Distinguish observations, inferences, and untested assumptions.

## Return a decision the owner can act on

- Give one recommended first customer and one sentence describing the product promise in their terms. Explain why this direction beats its strongest alternative and name the main reason it could fail.
- Show the smallest version end to end with a concrete household example. Walk through the first useful result, the real shopping trip, and the reason to return the next week. Include the path when a price or ingredient is missing if relevant.
- Specify what to reuse, what to remove from the first version, and what needs to be built. Recommend the delivery format and revenue test based on the chosen direction. Identify any data or integration dependency that could change the recommendation.
- Design the cheapest credible test for the next two weeks. State who participates, what they actually do on trip one and trip two, what counts as repeat use or demand, and what results would make the owner build, revise, or stop. Give the owner one action they can take next. Use the [household trial worksheet](HOUSEHOLD-TRIAL.md) where it helps.

Deliver the strategic recommendation before implementing a new product. Read the earlier study's recommendation and evidence notes first, then follow specific claims to source or the trial build record. Its suggested first audience and feature priorities are prior hypotheses for Astra to challenge.
