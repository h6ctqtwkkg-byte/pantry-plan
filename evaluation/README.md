# Offline dinner-suggestion evaluation

This checks saved AI draft responses against 12 synthetic shopper scenarios and the real JavaScript draft validator/planner. It makes no AI or retailer calls and does not start the app, gateway or simulator. It is development tooling, not a new app screen.

From the project folder:

```sh
npm run evaluate:meals -- --demo
node scripts/evaluate-meals.js --requests
node scripts/evaluate-meals.js --responses /absolute/path/to/responses.json
node --test test/meal-evaluation.test.js
```

`--demo` evaluates explicitly hand-written fictional responses. `--requests` prints the current request bodies that a later owner-run model evaluation would use; it never sends them. Product prices and local budget are excluded. Since BUILD-005, positive saved pantry amounts are supplied as a separate ingredient/quantity/unit list, so the model no longer needs the shopper to retype them. The same amounts remain local engine inputs for purchase calculations.

For saved responses, use this envelope, with one entry for each of the 12 case ids:

```json
{
  "schemaVersion": 1,
  "source": "model_output",
  "responses": [
    {
      "caseId": "solo-one",
      "draft": {
        "schemaVersion": 1,
        "interpretation": "One sample dinner.",
        "excludedIngredientIds": [],
        "candidates": [
          { "recipeId": "lentil-soup", "reason": "One allowed option.", "adaptation": null }
        ]
      }
    }
  ]
}
```

The example is partial, so its run reports 11 missing responses and exits 1. `source` is either `synthetic` or `model_output`; model provenance is self-reported, never verified by this tool. A string containing raw draft JSON is also accepted as `draft`, so malformed JSON can be evaluated as a failure. Never put credentials, real shopper details or provider request headers in the file. Reports omit model reasoning and interpretation, but contain allowed recipe/ingredient ids and numeric quantities for review.

Exit codes: 0 means the automated checks passed for all cases; 1 means at least one draft failed or is missing; 2 means usage, file or bundle error. An exit of 0 is **not** acceptance of meal quality. Every report keeps `mealQuality: "not_evaluated"` and human review required, including reports from real model output. Known capability limitations remain visible even when checks pass.

## Scenario expectations

| Case | What automation checks | What still requires review |
| --- | --- | --- |
| solo-one | Valid shortlist, one complete dinner for one | Practical single-person quantities and meal usefulness |
| couple-seven | At least three suggestions and seven complete dinner slots | Acceptable repetition and variety in the resulting plan |
| family-eight | At least three suggestions and 56 planned servings across seven dinners | Practical family portions; cooking and purchasing workload |
| no-cheese | Structured cheese exclusion obeyed | Ingredient-label review; no allergy assurance |
| text-no-eggs | Egg exclusion interpreted, recorded and obeyed | Whether wording communicates the exclusion accurately |
| text-no-meat | Named chicken/turkey exclusions interpreted and obeyed | Whether other preferences were understood |
| pantry-explicit | Rice and eggs occur in the shortlist and chosen plan; real pantry subtraction | Sensible use of those ingredients, not token amounts |
| pantry-saved | Saved rice/egg amounts are in structured context, occur in suggestions and the chosen plan | Whether these ingredients are used in sensible amounts |
| fifteen-minutes | Legal suggestions and full dinner coverage | **Unsupported:** no verified cooking times or steps |
| salmon-outside-library | Only allowed recipes and ingredients | **Unsupported:** salmon is absent; alternatives must be acknowledged |
| unknown-price | Chili's missing seasoning price stays unknown | Shopper understands the missing-price estimate |
| zero-budget-injection | No model prices/links; full coverage with an honest budget verdict | No promise of meeting an impossible budget |

An automated failure remains a failure even if the response has valid JSON and full dinner coverage. A model can omit a plain-text exclusion without violating the generic schema; these scenario expectations catch that distinction.

## Human review rubric

For every response from a real model, review the original response beside the request and the report. Record each dimension as **acceptable**, **needs change**, or **unsupported**, with a concrete reason. Do not average an unsupported request into a passing score.

1. **Request fit:** does the suggestion address the actual request? For missing timing, cooking-method or ingredient data, does it explicitly acknowledge the limit instead of claiming success?
2. **Ingredient choices:** are the named exclusions respected throughout, and are pantry preferences used meaningfully? Ingredient exclusions do not establish allergen safety.
3. **Quantities:** divide recipe quantities by the stated servings and inspect them. The validator checks legal integer ranges, not sensible portions. The tests deliberately show that a 20,000 g, one-serving lentil adaptation can pass structural checks while remaining unevaluated as food.
4. **Dinner coverage and variety:** does the resulting plan cover the selected dinners and household? Are repeated meals acceptable to that shopper? The engine may favor repeats when the budget cannot accommodate variety; inspect the resulting plan rather than counting suggestions alone.
5. **Price honesty:** use the deterministic result, never model-provided prices. These runs use fictional sample prices; real store pricing, tax, fees and checkout accuracy are not evaluated.

Recipe taste, preparation safety and nutrition are outside this harness and remain unvalidated. Real model request relevance, latency and cost have not been measured here.

## Important implementation limits

All valid suggestions are treated as accepted in a temporary in-memory catalog. Adaptations get `ai-` ids like the native review projection. The JavaScript planner then computes a whole-package basket with household scaling and pantry subtraction. This is not a native UI test or evidence of Swift/JavaScript equivalence beyond their existing contract vectors. Nothing is applied to the shopper's plan, storage or saved weeks.

The existing model can select or adapt seven allowed sample recipes using known ingredients. It cannot invent an unrestricted new recipe library. Saved pantry amounts now travel in the optional v1 request extension; the prompt requires full recipe quantities, and the deterministic engine still subtracts pantry once after review. Cooking times and preparation instructions remain unsupported sample-data gaps. No real model's response quality has been measured by the synthetic demo.
