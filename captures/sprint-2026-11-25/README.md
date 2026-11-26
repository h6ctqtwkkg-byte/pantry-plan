# Pantry Plan iPhone simulator review

Captured November 25, 2026 on the dedicated iPhone 17e simulator with iOS 26.4.1. Before uses the initial working tree, including the in-progress after-shopping flow. After uses the sprint implementation. The Plan, Shop and Cook modes use actual app layouts. Three- and seven-dinner plans, pickup counts and the recipe-card image also use explicit simulator fixtures. These captures establish what the app rendered under those inputs.

| Flow | Before | After |
| --- | --- | --- |
| Suggested dinners | [Plan](before/plan.png) | [Fresh launch](after/fresh-plan.png), [Plan with discovery and example total](after/plan.png) |
| Dinner discovery | [Empty Haiku entry](before/ideas.png) | [Offline ideas](after/discovery.png), [swap](after/swap.png), [weekday request](after/weekday-swap.png), [AI offline](after/ai-offline.png) |
| Week review | [Manual picker](before/choose.png) | [Three dinners](after/three-dinner-preview.png), [cheaper seven](after/cheap-seven.png), [previous plans](after/previous-plans.png) |
| Groceries | [In-store checklist](before/shop.png) | [Aisle checklist](after/shop.png), [Walmart preview](after/walmart.png), [repeat-send prompt](after/walmart-repeat.png), [confirm from Shop](after/pickup.png) |
| Cook | [Steps](before/cook.png) | [Steps](after/cook.png), [covered changes](after/cook-swap.png), [missing packages and options](after/cook-missing.png), [shortage in Cook](after/cook-missing-warning.png) |
| Custom recipes |  | [New dinner](after/custom-dinner.png), [recipe reference reader](after/recipe-photo.png) |
| Appearance and text |  | [Dark discovery](after/discovery-dark.png), [dark Shop](after/shop-dark.png), [dark Cook](after/cook-dark.png), [largest text Plan](after/plan-ax.png), [largest text discovery](after/discovery-ax.png), [largest text Cook](after/cook-ax.png) |

Xcode’s simulator test host could not connect to Device Service Hub on either iOS runtime. Native logic ran under the macOS Swift harness, and the iPhone layouts rendered through the simulator launch routes. The recipe image is a generated text fixture for the app’s local storage and reader. The camera sensor, iPhone permission prompts and VoiceOver gestures require a physical device. Retailer examples show demo prices and locally recorded states.
