// Package math for research/SATURDAY-TEXT-TEST.md. Run from the project folder: node research/saturday-text-week.mjs "$PWD" [people]
// Runs the project's web engine (src/) on Walmart prices read from walmart.com search results
// on 2026-11-18 with the header store set to Bentonville S Walton Blvd Supercenter (#100), guest session.
// Prices change: update the cents below the morning the text is sent, then rerun. Rice and oil are at home and carry no price.
import { pathToFileURL } from 'node:url';

const root = process.argv[2];
const { basketForSlots } = await import(pathToFileURL(root + '/src/meals.js').href);

const P = (id, name, unit, pname, label, qty, cents, item) =>
  ({ id, name, unit, product: { name: pname, label, packageQty: qty, priceCents: cents }, item });

const ingredients = [
  P('beef', 'Ground beef 80/20', 'g', '80% Lean / 20% Fat Ground Beef Chuck, 1 lb Roll', '1 lb roll', 454, 643, 15136791),
  P('tortillas', 'Flour tortillas', 'count', 'Great Value Medium Soft Taco Flour Tortillas', '10 ct', 10, 198, 953466267),
  P('seasoning', 'Taco seasoning', 'g', 'Great Value Taco Seasoning Mix, Original', '1 oz packet', 28, 50, 379517847),
  P('cheese', 'Shredded cheese', 'g', 'Great Value Fiesta Blend Finely Shredded Cheese', '8 oz bag', 227, 197, 10452562),
  P('salsa', 'Salsa', 'g', 'Great Value Thick and Chunky Salsa Medium', '16 oz jar', 454, 197, 3562572626),
  P('spaghetti', 'Spaghetti', 'g', 'Great Value Spaghetti', '16 oz box', 454, 136, 10534115),
  P('sauce', 'Pasta sauce', 'g', 'Great Value Traditional Pasta Sauce', '24 oz jar', 680, 214, 19758051),
  P('beans', 'Black beans', 'g', 'Great Value Black Beans', '15 oz can', 425, 92, 10534038),
  P('tomatoes', 'Petite diced tomatoes', 'g', 'Great Value Petite Diced Tomatoes', '14.5 oz can', 411, 96, 10416105),
  P('eggs', 'Eggs', 'count', 'Great Value Large White Eggs', '6 ct', 6, 96, 172144435),
  P('rice', 'White rice', 'g', 'White rice (at home)', 'at home', 907, null, null),
  P('oil', 'Cooking oil', 'ml', 'Cooking oil (at home)', 'at home', 1419, null, null),
];
const itemOf = Object.fromEntries(ingredients.map((i) => [i.id, i.item]));

// Two servings each. Portions follow research/MEAL-PORTIONS-2026-11-07.md where a matching starter dinner exists.
const R = (id, name, items) => ({ id, name, servings: 2, ingredients: items.map(([ingredientId, qty]) => ({ ingredientId, qty })) });
const recipes = [
  R('tacos', 'Beef tacos', [['beef', 227], ['tortillas', 6], ['seasoning', 14], ['cheese', 57], ['salsa', 113]]),
  R('spaghetti', 'Spaghetti with meat sauce', [['beef', 227], ['spaghetti', 227], ['sauce', 340], ['cheese', 50]]),
  R('quesadillas', 'Black bean & cheese quesadillas', [['tortillas', 4], ['beans', 212], ['cheese', 100], ['salsa', 76], ['oil', 10]]),
  R('bowls', 'Beef & bean burrito bowls', [['beef', 227], ['beans', 212], ['cheese', 57], ['salsa', 113], ['seasoning', 14], ['rice', 150], ['oil', 10]]),
  R('chili', 'Beef & bean chili', [['beef', 227], ['beans', 425], ['tomatoes', 411], ['seasoning', 14], ['cheese', 50], ['oil', 10]]),
  R('burritos', 'Egg & cheese breakfast burritos', [['eggs', 6], ['tortillas', 4], ['cheese', 60], ['salsa', 100], ['oil', 10]]),
];

const catalog = { ingredients: ingredients.map(({ item, ...rest }) => rest), recipes };
const pantry = { rice: 907, oil: 1419 };
const $ = (c) => (c === null || c === undefined ? 'unknown' : `$${(c / 100).toFixed(2)}`);
const people = Number(process.argv[3] ?? 2); // optional household size, 1-8
const basket = (slots) => basketForSlots(catalog, { slots, people, budgetCents: 4000, pantry });

function show(title, slots) {
  const b = basket(slots);
  console.log(`\n== ${title}: ${slots.join(' + ')}`);
  for (const l of b.purchaseLines) {
    console.log(`  ${l.name.padEnd(22)} need ${String(l.toBuy).padStart(4)} ${l.unit.padEnd(5)} -> ${l.packages} x ${l.packageLabel.padEnd(12)} @ ${$(l.unitPriceCents)} = ${$(l.lineTotalCents).padStart(6)}  left ${l.purchasedLeftover} ${l.unit}`);
  }
  const pk = b.purchaseLines.reduce((s, l) => s + l.packages, 0);
  console.log(`  lines ${b.purchaseLines.length}, packages ${pk}, subtotal ${$(b.totals.subtotalCents)}, missing ${b.totals.missingPriceCount}, budget ${b.budget.status}`);
  const link = 'https://affil.walmart.com/cart/addToCart?items=' + b.purchaseLines.map((l) => `${itemOf[l.ingredientId]}%7C${l.packages}`).join(',');
  console.log(`  one link: ${link}`);
  return b;
}

const base = show('Default week', ['tacos', 'spaghetti', 'quesadillas']);
show('Reply 2 on dinner 1 (bowls)', ['bowls', 'spaghetti', 'quesadillas']);
show('Reply 2 on dinner 2 / Codex example: keep taco night, no pasta', ['tacos', 'chili', 'quesadillas']);
show('Reply 2 on dinner 3 (breakfast burritos)', ['tacos', 'spaghetti', 'burritos']);

const sep = ['tacos', 'spaghetti', 'quesadillas'].map((d) => basket([d]).totals.subtotalCents);
console.log(`\nDefault week bought dinner by dinner: ${sep.map($).join(' + ')} = ${$(sep.reduce((s, c) => s + c, 0))} vs shared ${$(base.totals.subtotalCents)}`);
console.log(`Below-$35 gap for the default week: ${$(3500 - base.totals.subtotalCents)}`);

// Every combination of the three "reply a number to switch" choices, as markdown rows.
console.log('\n| Dinners | Items / packs | Subtotal | One link |\n| --- | --- | ---: | --- |');
const names = Object.fromEntries(recipes.map((r) => [r.id, r.name]));
for (const a of ['tacos', 'bowls']) for (const b of ['spaghetti', 'chili']) for (const c of ['quesadillas', 'burritos']) {
  const k = basket([a, b, c]);
  const pk = k.purchaseLines.reduce((s, l) => s + l.packages, 0);
  const link = 'https://affil.walmart.com/cart/addToCart?items=' + k.purchaseLines.map((l) => `${itemOf[l.ingredientId]}%7C${l.packages}`).join(',');
  console.log(`| ${[a, b, c].map((id) => names[id]).join(' · ')} | ${k.purchaseLines.length} / ${pk} | ${$(k.totals.subtotalCents)} | [Add all](${link}) |`);
}
