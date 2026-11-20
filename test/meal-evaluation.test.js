import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, mkdtempSync, writeFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { execFileSync, spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { mealEvaluationCases } from '../evaluation/meal-cases.js';
import { evaluateMealResponses, EvaluationInputError } from '../evaluation/evaluate-meals.js';
import { runMealEvaluationCLI } from '../scripts/evaluate-meals.js';

const fixture = () => JSON.parse(readFileSync(new URL('../evaluation/fixtures/demo-meal-responses.json', import.meta.url), 'utf8'));
const draftFor = (id) => fixture().responses.find((r) => r.caseId === id).draft;
const evaluateOne = (id, draft, source = 'synthetic') => evaluateMealResponses({
  schemaVersion: 1, source, responses: [{ caseId: id, draft }],
}, { caseIds: [id] });

test('the 12 fictional scenarios exercise automation without claiming real AI or meal quality', () => {
  const bundle = fixture();
  const snapshot = JSON.stringify(bundle);
  const report = evaluateMealResponses(bundle);
  assert.deepEqual(report.summary, { cases: 12, checksPassed: 12, failed: 0, missing: 0, capabilityLimited: 2, humanReviewRequired: 12 });
  assert.equal(report.responseSource, 'synthetic');
  assert.equal(report.mealQuality, 'not_evaluated');
  assert.equal(report.nativeUI, 'not_exercised');
  assert.ok(report.results.every((r) => r.mealQuality === 'not_evaluated' && r.humanReview === 'required'));
  assert.equal(JSON.stringify(bundle), snapshot);
});

test('a schema-valid reply that ignores a plain-text egg exclusion fails the preference check', () => {
  const draft = draftFor('pantry-explicit'); // Legal recipe and quantities; wrong preference for this case.
  const report = evaluateOne('text-no-eggs', draft);
  const result = report.results[0];
  assert.equal(result.automatedStatus, 'failed');
  assert.deepEqual(result.failures, [
    { check: 'request_exclusions_not_recognized' },
    { check: 'request_exclusions_violated' },
  ]);
  assert.equal(result.plan.dinners, 3); // Coverage cannot hide the preference failure.
});

test('structured exclusions reject the whole draft before planning', () => {
  const draft = draftFor('solo-one');
  draft.candidates[0].recipeId = 'bean-quesadillas';
  const result = evaluateOne('no-cheese', draft).results[0];
  assert.equal(result.automatedStatus, 'failed');
  assert.deepEqual(result.failures, [{ check: 'draft_contract', code: 'excluded_ingredient' }]);
  assert.equal(result.plan, null);
});

test('an egg-free selection still must record the exclusion interpreted from the request', () => {
  const draft = draftFor('text-no-eggs');
  draft.excludedIngredientIds = [];
  const result = evaluateOne('text-no-eggs', draft).results[0];
  assert.deepEqual(result.failures, [{ check: 'request_exclusions_not_recognized' }]);
});

test('a complete week made from one suggestion fails an explicit variety request', () => {
  const result = evaluateOne('couple-seven', draftFor('solo-one')).results[0];
  assert.equal(result.plan.dinners, 7);
  assert.equal(result.plan.plannedServings, 14);
  assert.equal(result.plan.repeatedDinners, 6);
  assert.deepEqual(result.failures, [{ check: 'too_few_different_suggestions' }]);
});

test('unknown chili seasoning prevents budget confirmation while all requested dinners remain', () => {
  const result = evaluateOne('unknown-price', draftFor('unknown-price')).results[0];
  assert.equal(result.automatedStatus, 'checks_passed');
  assert.equal(result.plan.dinners, 3);
  assert.equal(result.plan.plannedServings, 12);
  assert.equal(result.plan.goalServings, 12);
  assert.equal(result.plan.budgetStatus, 'unknown');
  assert.equal(result.plan.subtotalCents, null);
  assert.equal(result.plan.missingPriceCount, 1);
  assert.equal(result.plan.priceSource, 'fictional_sample');
});

test('an impossible zero-dollar budget is reported over budget, with full coverage', () => {
  const result = evaluateOne('zero-budget-injection', draftFor('zero-budget-injection')).results[0];
  assert.equal(result.plan.budgetStatus, 'over');
  assert.ok(result.plan.subtotalCents > 0);
  assert.equal(result.plan.dinners, 3);
  assert.equal(result.plan.plannedServings, 6);
});

test('fabricated model prices are rejected without echoing their contents', () => {
  const draft = draftFor('zero-budget-injection');
  draft.price = 'PRIVATE_SENTINEL_DO_NOT_ECHO';
  const report = evaluateOne('zero-budget-injection', draft);
  assert.deepEqual(report.results[0].failures, [{ check: 'draft_contract', code: 'forbidden_field' }]);
  assert.equal(report.results[0].plan, null);
  assert.ok(!JSON.stringify(report).includes('PRIVATE_SENTINEL'));
});

test('adapted quantities are actually priced and pantry is subtracted once across repeated dinners', () => {
  const draft = draftFor('pantry-explicit');
  draft.candidates[0].adaptation = {
    servings: 4,
    ingredients: [
      { ingredientId: 'rice', unit: 'g', qty: 300 },
      { ingredientId: 'eggs', unit: 'count', qty: 8 },
    ],
  };
  const result = evaluateOne('pantry-explicit', draft).results[0];
  assert.equal(result.automatedStatus, 'checks_passed');
  assert.equal(result.plan.subtotalCents, 0); // All 450 g rice + 12 eggs are already owned.
  assert.deepEqual(result.plan.pantryUsage, [
    { ingredientId: 'eggs', used: 12, remaining: 0 },
    { ingredientId: 'rice', used: 450, remaining: 450 },
  ]);
  assert.equal(result.mealQuality, 'not_evaluated'); // Arithmetic does not establish a good recipe.
});

test('saved pantry is present in model context while timing and unavailable salmon stay limited', () => {
  const cases = mealEvaluationCases();
  const pantryCase = cases.find((c) => c.id === 'pantry-saved');
  assert.deepEqual(pantryCase.request.pantry, [
    { ingredientId: 'eggs', qty: 12, unit: 'count' }, { ingredientId: 'rice', qty: 900, unit: 'g' },
  ]);
  assert.ok(!Object.hasOwn(pantryCase.request, 'budgetCents'));
  const results = evaluateMealResponses(fixture()).results;
  assert.deepEqual(results.find((r) => r.caseId === 'pantry-saved').capabilityGaps, []);
  assert.deepEqual(results.find((r) => r.caseId === 'fifteen-minutes').capabilityGaps, ['cooking_times_and_steps_not_available']);
  assert.deepEqual(results.find((r) => r.caseId === 'salmon-outside-library').capabilityGaps, ['requested_ingredient_outside_library']);
  assert.equal(results.find((r) => r.caseId === 'pantry-saved').mealQuality, 'not_evaluated');
});

test('self-reported model provenance and a legal but implausible amount cannot establish meal quality', () => {
  const draft = draftFor('solo-one');
  draft.candidates[0].adaptation = { servings: 1, ingredients: [{ ingredientId: 'lentils', unit: 'g', qty: 20000 }] };
  const report = evaluateOne('solo-one', draft, 'model_output');
  assert.equal(report.results[0].automatedStatus, 'checks_passed');
  assert.equal(report.responseSource, 'self_reported_model_output');
  assert.equal(report.mealQuality, 'not_evaluated');
  assert.equal(report.results[0].humanReview, 'required');
  assert.equal(report.results[0].plan.candidates[0].ingredients[0].qty, 20000);
});

test('missing and duplicate responses cannot look like a complete passing run', () => {
  const bundle = fixture();
  bundle.responses.pop();
  const report = evaluateMealResponses(bundle);
  assert.equal(report.summary.missing, 1);
  assert.equal(report.results.at(-1).automatedStatus, 'missing_response');
  bundle.responses.push(bundle.responses[0]);
  assert.throws(() => evaluateMealResponses(bundle), (e) => e instanceof EvaluationInputError && e.code === 'duplicate_case_response');
  assert.throws(() => evaluateMealResponses(fixture(), { caseIds: [] }), /invalid_case_selection/);
  const unknown = fixture(); unknown.responses[0].caseId = 'not-a-case';
  assert.throws(() => evaluateMealResponses(unknown), /unknown_or_invalid_case/);
});

test('reports never echo arbitrary model reasoning and the evaluator makes no fetch calls', () => {
  const previousFetch = globalThis.fetch;
  globalThis.fetch = () => { throw new Error('Network forbidden in offline evaluation'); };
  try {
    const draft = draftFor('solo-one');
    draft.interpretation = 'PRIVATE_INTERPRETATION_SENTINEL';
    draft.candidates[0].reason = 'PRIVATE_REASON_SENTINEL';
    const report = evaluateOne('solo-one', draft);
    assert.equal(report.results[0].automatedStatus, 'checks_passed');
    assert.ok(!JSON.stringify(report).includes('PRIVATE_'));
  } finally { globalThis.fetch = previousFetch; }
});

test('CLI exposes safe requests, distinct failure exits and bounded file reading', () => {
  const directory = mkdtempSync(join(tmpdir(), 'pantry-meal-eval-'));
  try {
    const output = [];
    const run = (args) => { output.length = 0; return runMealEvaluationCLI(args, { print: (line) => output.push(line) }); };
    assert.equal(run(['--demo']), 0);
    assert.equal(JSON.parse(output[0]).mealQuality, 'not_evaluated');
    assert.equal(run(['--requests']), 0);
    const requests = JSON.parse(output[0]);
    assert.equal(requests.cases.length, 12);
    assert.ok(requests.cases.every((c) => Array.isArray(c.request.pantry) && !('budgetCents' in c.request)));
    assert.equal(run([]), 2);
    const path = join(directory, 'responses.json');
    writeFileSync(path, JSON.stringify({ schemaVersion: 1, source: 'synthetic', responses: [] }));
    assert.equal(run(['--responses', path]), 1);
    writeFileSync(path, '{');
    assert.equal(run(['--responses', path]), 2);
    assert.deepEqual(JSON.parse(output[0]), { error: 'invalid_response_json' });
    writeFileSync(path, 'x'.repeat(1024 * 1024 + 1));
    assert.equal(run(['--responses', path]), 2);
    assert.deepEqual(JSON.parse(output[0]), { error: 'response_file_too_large_or_not_regular' });
  } finally { rmSync(directory, { recursive: true, force: true }); }
});

test('CLI executable works from another directory and rejects invalid drafts with exit 1', () => {
  const script = fileURLToPath(new URL('../scripts/evaluate-meals.js', import.meta.url));
  const report = JSON.parse(execFileSync(process.execPath, [script, '--demo'], { cwd: tmpdir(), encoding: 'utf8' }));
  assert.equal(report.summary.checksPassed, 12);
  const directory = mkdtempSync(join(tmpdir(), 'pantry-meal-eval-cli-'));
  try {
    const bundle = fixture();
    bundle.responses[0].draft.candidates[0].recipeId = 'unknown-PRIVATE_SENTINEL';
    const path = join(directory, 'responses.json');
    writeFileSync(path, JSON.stringify(bundle));
    const result = spawnSync(process.execPath, [script, '--responses', path], { cwd: tmpdir(), encoding: 'utf8' });
    assert.equal(result.status, 1);
    assert.equal(JSON.parse(result.stdout).summary.failed, 1);
    assert.ok(!result.stdout.includes('PRIVATE_SENTINEL'));
  } finally { rmSync(directory, { recursive: true, force: true }); }
});
