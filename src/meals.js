// Dinner-slot adapter: turns a list of dinner slots (recipe ids, repeats allowed)
// scaled to a household into unique recipe records the unchanged engine accepts.
// Pure: no DOM, no storage.
import { computeBasket, indexCatalog, ValidationError } from './engine.js';

export const DINNER_LIMITS = Object.freeze({ minDinners: 1, maxDinners: 7, minPeople: 1, maxPeople: 8 });

function assertInt(v, field, min, max) {
  if (typeof v !== 'number' || !Number.isInteger(v) || v < min || v > max) {
    throw new ValidationError(`${field} must be a whole number from ${min} to ${max}.`, field);
  }
  return v;
}

/**
 * Conservative scaling: ceil(qty * people / servings) in exact integer math.
 * Applies to grams, millilitres and counts alike, so counts are never fractional
 * and nothing is scaled down below what the ratio requires.
 */
export function scaleQty(qty, people, servings) {
  assertInt(qty, 'Quantity', 1, 10_000_000);
  assertInt(people, 'People', 1, 1000);
  assertInt(servings, 'Servings', 1, 1000);
  return Math.floor((qty * people + servings - 1) / servings);
}

export function slotRecipeId(index, recipeId) {
  return `dinner-${index + 1}:${recipeId}`;
}

function validateSlots(slots, recipesById) {
  if (!Array.isArray(slots)) throw new ValidationError('Dinner slots must be a list.', 'slots');
  assertInt(slots.length, 'Dinners', DINNER_LIMITS.minDinners, DINNER_LIMITS.maxDinners);
  for (const id of slots) {
    if (!recipesById.has(id)) throw new ValidationError(`Unknown recipe ${id}.`, 'slots');
  }
}

// Internal: assumes catalog already validated.
export function expandSlotsUnchecked(catalog, recipesById, slots, people) {
  const recipes = slots.map((rid, i) => {
    const r = recipesById.get(rid);
    return {
      id: slotRecipeId(i, rid),
      name: r.name,
      baseRecipeId: rid,
      dinner: i + 1,
      servings: people,
      ingredients: r.ingredients.map((x) => ({
        ingredientId: x.ingredientId,
        qty: scaleQty(x.qty, people, r.servings),
      })),
    };
  });
  return { catalog: { meta: catalog.meta, ingredients: catalog.ingredients, recipes }, recipeIds: recipes.map((r) => r.id) };
}

export function expandSlots(catalog, slots, people) {
  const { recipes } = indexCatalog(catalog);
  assertInt(people, 'People', DINNER_LIMITS.minPeople, DINNER_LIMITS.maxPeople);
  validateSlots(slots, recipes);
  return expandSlotsUnchecked(catalog, recipes, slots, people);
}

/** Basket for dinner slots. Coverage goal = people x dinners (dinners only). */
export function basketForSlots(catalog, { slots, people, budgetCents, pantry }) {
  const { catalog: c, recipeIds } = expandSlots(catalog, slots, people);
  return computeBasket(c, { adults: people, mealsPerPerson: slots.length, budgetCents, pantry, recipeIds });
}

/** Spread repeats out: [A,A,A,B] -> [A,B,A,A]. Deterministic. */
export function orderSlots(ids) {
  const groups = new Map();
  for (const id of ids) groups.set(id, (groups.get(id) ?? 0) + 1);
  const out = [];
  while (out.length < ids.length) {
    for (const [id, n] of groups) {
      if (n > 0) { out.push(id); groups.set(id, n - 1); }
    }
  }
  return out;
}

/** Replace the recipe in one dinner slot. Repeats are allowed. */
export function swapSlot(slots, index, recipeId, catalog) {
  if (!Number.isInteger(index) || index < 0 || index >= slots.length) {
    throw new ValidationError('That dinner does not exist.', 'swap');
  }
  if (catalog && !catalog.recipes.some((r) => r.id === recipeId)) {
    throw new ValidationError(`Unknown recipe ${recipeId}.`, 'swap');
  }
  if (slots[index] === recipeId) throw new ValidationError('Pick a different recipe to swap in.', 'swap');
  const next = slots.slice();
  next[index] = recipeId;
  return next;
}
