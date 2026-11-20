// Dependency-free CLI. Every mode is offline and never reads an API key.
import { openSync, fstatSync, readSync, closeSync, realpathSync } from 'node:fs';
import { pathToFileURL } from 'node:url';
import { EvaluationInputError, evaluateMealResponses } from '../evaluation/evaluate-meals.js';
import { mealEvaluationCases } from '../evaluation/meal-cases.js';

const MAX_INPUT_BYTES = 1024 * 1024;

function readBundle(path) {
  let fd;
  try {
    fd = openSync(path, 'r');
    const stat = fstatSync(fd);
    if (!stat.isFile() || stat.size > MAX_INPUT_BYTES) throw new EvaluationInputError('response_file_too_large_or_not_regular');
    const buffer = Buffer.alloc(MAX_INPUT_BYTES + 1);
    let size = 0;
    while (size < buffer.length) {
      const bytes = readSync(fd, buffer, size, buffer.length - size, null);
      if (!bytes) break;
      size += bytes;
    }
    if (size > MAX_INPUT_BYTES) throw new EvaluationInputError('response_file_too_large_or_not_regular');
    try { return JSON.parse(buffer.subarray(0, size).toString('utf8')); }
    catch { throw new EvaluationInputError('invalid_response_json'); }
  } finally {
    if (fd !== undefined) closeSync(fd);
  }
}

export function runMealEvaluationCLI(args, { print = console.log } = {}) {
  if (args.length === 1 && args[0] === '--requests') {
    // Exact gateway request contexts, including pantry quantities; no prices or local budget.
    print(JSON.stringify({ schemaVersion: 1, cases: mealEvaluationCases().map((c) => ({ caseId: c.id, request: c.request, capabilityGaps: c.capabilityGaps })) }, null, 2));
    return 0;
  }
  const demo = args.length === 1 && args[0] === '--demo';
  const supplied = args.length === 2 && args[0] === '--responses';
  if (!demo && !supplied) {
    print('Usage: node scripts/evaluate-meals.js --demo | --requests | --responses <file.json>');
    print('Offline only. Exit 0 means automated checks passed; meal quality still needs human review.');
    return 2;
  }
  try {
    const bundle = readBundle(demo ? new URL('../evaluation/fixtures/demo-meal-responses.json', import.meta.url) : args[1]);
    const report = evaluateMealResponses(bundle);
    print(JSON.stringify(report, null, 2));
    return report.summary.failed || report.summary.missing ? 1 : 0;
  } catch (error) {
    const code = error instanceof EvaluationInputError ? error.code : 'evaluation_error';
    print(JSON.stringify({ error: code }));
    return 2;
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(realpathSync(process.argv[1])).href) {
  process.exitCode = runMealEvaluationCLI(process.argv.slice(2));
}
