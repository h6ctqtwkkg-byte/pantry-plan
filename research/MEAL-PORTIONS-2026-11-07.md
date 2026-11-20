# Starter dinner portion review

Reviewed the seven native starter dinners for one, two, four and eight people. Recipe amounts remain sample quantities awaiting a kitchen trial. The source project was copied into the current Pantry Plan workspace, including the earlier storage fixes whose full verification is deferred.

## Corrected cooking portions

The dinner adapter rounds every ingredient up to a whole base unit. That is practical for buying cans, but it previously told a solo cook to use an entire six-serving seasoning packet. Native dinner ingredients and ingredient usage details now derive fractional cans, onions and packets from the original recipe ratio. Instructions refer to those listed portions.

| Dinner | One-person review | Result |
| --- | --- | --- |
| Chicken and black bean rice bowls | 175 g chicken, 75 g dry rice, 1/2 can beans | Bean cooking portion corrected. |
| Turkey and kidney bean chili | 152 g turkey, 1/3 can each of beans and tomatoes, 1/6 onion and seasoning packet | Four count ingredients corrected. |
| Egg fried rice | 2 eggs, 75 g dry rice, 85 g vegetables, 12 ml soy sauce | No count rounding issue. Rice instructions already specify dry weight. |
| Turkey marinara pasta | 114 g turkey, 114 g dry pasta, 170 g sauce, 25 g cheese | No count rounding issue. Test appetite and pasta yield in the kitchen. |
| Black bean and cheese quesadillas | 2 tortillas, 1/4 can beans, 50 g cheese, 38 g salsa | Bean cooking portion corrected. Test filling and tortilla size. |
| Lentil, carrot and tomato soup | 76 g dry lentils, 50 g carrots, 1/6 onion and tomato can | Onion and tomato portions corrected. Water remains an adjustable starting amount. |
| Egg and salsa wraps | 3 eggs, 2 tortillas, 30 g cheese, 50 g salsa | No count rounding issue. Test filling and tortilla size. |

Shopping continues to reserve whole items per dinner. For example, two solo quesadilla dinners still reserve two cans even though their cooking portions total half a can. The UI now describes this rounding. Sharing partial containers between dinners requires a separate purchasing change. Pack-count and price-per-pack entry use the existing fields.

## Cooking reference checks

The fried-rice method cooks rice according to its package before combining it with vegetables and eggs. This matches the sequence in UConn's reference. Pantry Plan's ingredient amounts are its own sample recipe. [UConn fried rice](https://communitynutrition-cahnr.media.uconn.edu/wp-content/uploads/sites/3067/2020/08/Easy-Vegetable-Fried-Rice-English-Spanish.pdf)

The poultry instructions use 165°F and the fried-rice egg mixture uses 160°F. These match the corresponding federal cooking-temperature guidance. [FoodSafety.gov](https://www.foodsafety.gov/food-safety-charts/safe-minimum-internal-temperatures)

The quesadilla reference uses drained, rinsed beans and divides filling between tortillas. This supports the preparation method, while the app's filling quantity and tortilla size still need testing. [Nebraska Extension quesadillas](https://food.unl.edu/recipe/easy-black-bean-and-cheese-quesadillas/)

Lentil instructions retain sorting, rinsing, simmering until tender, and adjusting water. The Maryland soup and Iowa State lentil guidance use different liquid ratios and recipes, so neither establishes the exact yield or cooking time of Pantry Plan's sample soup. [Maryland soup](https://extension.umd.edu/programs/family-consumer-sciences/snap-ed/eat-smart/recipes/vegetable-lentil-soup), [Iowa State lentils](https://spendsmart.extension.iastate.edu/pantry-picks/lentils/)

## Verification

A sandboxed Mac executable using the production Core sources passed 28 starter-dinner/household checks. It checked exact fractional ratios, integer shopping coverage, solo seasoning and bean regressions, and adapted-recipe and missing/mismatched-source handling. Changed SwiftUI and regression-test source passed syntax parsing.

Two regression tests were added to ShoppingFlowTests for the next full suite run. Independent source review found no blocker in the current call paths. The full suite, updated signed iPhone build, rendered screens and kitchen trial remain pending. The simulator stayed off.
