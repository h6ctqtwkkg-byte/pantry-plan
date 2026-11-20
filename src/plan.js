// Pure helpers for meal selection, swaps and undo. No DOM.
import { ValidationError } from './engine.js';

/** Replace fromId with toId at the same position. Returns a new array. */
export function swapMeal(recipeIds, fromId, toId) {
  const idx = recipeIds.indexOf(fromId);
  if (idx === -1) throw new ValidationError(`Cannot swap: ${fromId} is not in the plan.`, 'swap');
  if (fromId === toId) throw new ValidationError('Pick a different meal to swap in.', 'swap');
  if (recipeIds.includes(toId)) throw new ValidationError(`${toId} is already in the plan.`, 'swap');
  const next = recipeIds.slice();
  next[idx] = toId;
  return next;
}

export function toggleMeal(recipeIds, id) {
  return recipeIds.includes(id) ? recipeIds.filter((x) => x !== id) : [...recipeIds, id];
}

// Undo history for swaps. Arrays are copied so callers cannot mutate history.
export function createHistory(recipeIds) {
  return { past: [], present: recipeIds.slice() };
}

export function commit(history, nextRecipeIds) {
  return { past: [...history.past, history.present.slice()], present: nextRecipeIds.slice() };
}

export function canUndo(history) {
  return history.past.length > 0;
}

export function undo(history) {
  if (!canUndo(history)) return history;
  const past = history.past.slice();
  const present = past.pop();
  return { past, present };
}
