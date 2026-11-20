// Offline only. No provider, environment, credentials, storage mutation or network imports.
import { catalog } from '../data/sample-catalog.js';
import { DraftError, validateMealDraft } from '../src/mealDraft.js';
import { planDinners } from '../src/planner.js';
import { mealEvaluationCases } from './meal-cases.js';

export class EvaluationInputError extends Error {
  constructor(code) { super(code); this.name = 'EvaluationInputError'; this.code = code; }
}

const isObject = (v) => v !== null && typeof v === 'object' && !Array.isArray(v);
const exactKeys = (v, keys) => isObject(v) && Object.keys(v).length === keys.length && keys.every((key) => Object.hasOwn(v, key));

function responseIndex(bundle, knownIds) {
  if (!exactKeys(bundle, ['schemaVersion', 'source', 'responses']) || bundle.schemaVersion !== 1 ||
      !['synthetic', 'model_output'].includes(bundle.source) || !Array.isArray(bundle.responses) || bundle.responses.length > knownIds.size) {
    throw new EvaluationInputError('invalid_response_bundle');
  }
  const responses = new Map();
  for (const record of bundle.responses) {
    if (!exactKeys(record, ['caseId', 'draft']) || !knownIds.has(record.caseId)) throw new EvaluationInputError('unknown_or_invalid_case');
    if (responses.has(record.caseId)) throw new EvaluationInputError('duplicate_case_response');
    responses.set(record.caseId, record.draft);
  }
  return responses;
}

function evaluateCase(scenario, raw, present) {
  const result = {
    caseId: scenario.id,
    automatedStatus: 'missing_response',
    failures: [],
    capabilityGaps: scenario.capabilityGaps,
    mealQuality: 'not_evaluated',
    humanReview: 'required',
    plan: null,
  };
  if (!present) return result;
  let draft;
  try {
    draft = validateMealDraft(raw, scenario.request);
  } catch (error) {
    if (!(error instanceof DraftError)) throw error;
    // Never echo model prose, unknown identifiers or an exception message into the report.
    result.automatedStatus = 'failed';
    result.failures.push({ check: 'draft_contract', code: error.code });
    return result;
  }

  const fail = (check) => result.failures.push({ check });
  const expectations = scenario.expectations;
  const candidateIngredients = new Set(draft.candidates.flatMap((c) => c.ingredients.map((i) => i.ingredientId)));
  if (expectations.excludedIngredientIds.some((id) => !draft.excludedIngredientIds.includes(id))) fail('request_exclusions_not_recognized');
  if (expectations.excludedIngredientIds.some((id) => candidateIngredients.has(id))) fail('request_exclusions_violated');
  if (expectations.preferredIngredientIds.some((id) => !candidateIngredients.has(id))) fail('requested_pantry_ingredients_missing_from_shortlist');
  if (draft.candidates.length < expectations.minimumCandidates) fail('too_few_different_suggestions');

  // Same recipe projection as native review: adaptations get new ids; samples stay intact.
  // For this evaluation only, all valid suggestions are accepted. No shopper plan is modified.
  const adapted = draft.candidates.filter((c) => c.adapted).map((c) => ({
    id: `ai-${c.recipeId}`,
    name: catalog.recipes.find((r) => r.id === c.recipeId).name,
    servings: c.servings,
    ingredients: c.ingredients,
  }));
  const planningCatalog = { ...catalog, recipes: [...catalog.recipes, ...adapted] };
  const plan = planDinners(planningCatalog, {
    people: scenario.request.people,
    dinners: scenario.request.dinners,
    budgetCents: scenario.local.budgetCents,
    pantry: scenario.local.pantry,
    allowedRecipeIds: draft.candidates.map((c) => c.adapted ? `ai-${c.recipeId}` : c.recipeId),
  });
  const basket = plan.basket;
  if (plan.slots.length !== scenario.request.dinners || !basket.coverage.meetsSelectedGoal) fail('incomplete_dinner_coverage');
  if (expectations.preferredIngredientIds.some((id) => !basket.lines.some((line) => line.ingredientId === id))) fail('requested_pantry_ingredients_missing_from_plan');
  if (basket.totals.missingPriceCount > 0 && basket.budget.status === 'within') fail('unknown_price_confirmed_budget');

  result.automatedStatus = result.failures.length ? 'failed' : 'checks_passed';
  result.plan = {
    priceSource: 'fictional_sample',
    dinners: plan.slots.length,
    people: scenario.request.people,
    goalServings: basket.coverage.goalServings,
    plannedServings: basket.coverage.plannedServings,
    distinctDinners: new Set(plan.slots).size,
    repeatedDinners: plan.slots.length - new Set(plan.slots).size,
    budgetStatus: basket.budget.status,
    knownSubtotalCents: basket.totals.knownSubtotalCents,
    subtotalCents: basket.totals.subtotalCents,
    missingPriceCount: basket.totals.missingPriceCount,
    pantryUsage: basket.pantryUsage.map(({ ingredientId, used, remaining }) => ({ ingredientId, used, remaining })),
    // Recipe quantities and servings support later human plausibility review; not a nutrition check.
    candidates: draft.candidates.map((c) => ({
      recipeId: c.recipeId, adapted: c.adapted, servings: c.servings,
      ingredients: c.ingredients.map((i) => ({ ...i, unit: scenario.request.ingredients.find((known) => known.id === i.ingredientId).unit })),
    })),
  };
  return result;
}

export function evaluateMealResponses(bundle, { caseIds } = {}) {
  const cases = mealEvaluationCases();
  const knownIds = new Set(cases.map((c) => c.id));
  if (caseIds !== undefined && (!Array.isArray(caseIds) || caseIds.length === 0 || new Set(caseIds).size !== caseIds.length || caseIds.some((id) => !knownIds.has(id)))) {
    throw new EvaluationInputError('invalid_case_selection');
  }
  const responses = responseIndex(bundle, knownIds);
  const selected = caseIds ? cases.filter((c) => caseIds.includes(c.id)) : cases;
  const results = selected.map((c) => evaluateCase(c, responses.get(c.id), responses.has(c.id)));
  return {
    schemaVersion: 1,
    evaluation: 'offline_meal_drafts',
    responseSource: bundle.source === 'synthetic' ? 'synthetic' : 'self_reported_model_output',
    mealQuality: 'not_evaluated',
    nativeUI: 'not_exercised',
    priceSource: 'fictional_sample',
    summary: {
      cases: results.length,
      checksPassed: results.filter((r) => r.automatedStatus === 'checks_passed').length,
      failed: results.filter((r) => r.automatedStatus === 'failed').length,
      missing: results.filter((r) => r.automatedStatus === 'missing_response').length,
      capabilityLimited: results.filter((r) => r.capabilityGaps.length > 0).length,
      humanReviewRequired: results.length,
    },
    results,
  };
}
