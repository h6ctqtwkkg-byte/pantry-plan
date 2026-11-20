// SAMPLE DATA ONLY.
// Prices are FICTIONAL. They are not from any store, were not observed anywhere,
// and must not be presented as real prices. Recipes are UNVALIDATED: quantities
// were written for this demo, not tested in a kitchen or checked by a dietitian.
// No nutrition values are included on purpose.
// One price is intentionally missing (chili seasoning) to demonstrate the
// "price unknown" behaviour.

export const SAMPLE_NOTICE =
  'Sample data: fictional prices and unvalidated recipes. Not real store prices, availability or nutrition.';

export const catalog = {
  meta: {
    dataset: 'sample-v1',
    pricesAreFictional: true,
    recipesAreUnvalidated: true,
    store: 'Example Mart (fictional)',
  },
  ingredients: [
    { id: 'chicken-breast', name: 'Chicken breast', unit: 'g', product: { name: 'Chicken breast, boneless', label: '680 g tray', packageQty: 680, priceCents: 699 } },
    { id: 'ground-turkey', name: 'Ground turkey', unit: 'g', product: { name: 'Ground turkey 93/7', label: '454 g pack', packageQty: 454, priceCents: 499 } },
    { id: 'eggs', name: 'Eggs', unit: 'count', product: { name: 'Large eggs', label: 'dozen (12)', packageQty: 12, priceCents: 249 } },
    { id: 'rice', name: 'White rice', unit: 'g', product: { name: 'Long-grain white rice', label: '907 g bag', packageQty: 907, priceCents: 199 } },
    { id: 'pasta', name: 'Pasta', unit: 'g', product: { name: 'Penne pasta', label: '454 g box', packageQty: 454, priceCents: 129 } },
    { id: 'tortillas', name: 'Flour tortillas', unit: 'count', product: { name: 'Flour tortillas', label: '10-pack', packageQty: 10, priceCents: 279 } },
    { id: 'black-beans', name: 'Black beans', unit: 'count', product: { name: 'Black beans, canned', label: '1 can (439 g)', packageQty: 1, priceCents: 89 } },
    { id: 'kidney-beans', name: 'Kidney beans', unit: 'count', product: { name: 'Kidney beans, canned', label: '1 can (439 g)', packageQty: 1, priceCents: 89 } },
    { id: 'lentils', name: 'Dry lentils', unit: 'g', product: { name: 'Brown lentils, dry', label: '454 g bag', packageQty: 454, priceCents: 149 } },
    { id: 'diced-tomatoes', name: 'Diced tomatoes', unit: 'count', product: { name: 'Diced tomatoes, canned', label: '1 can (411 g)', packageQty: 1, priceCents: 99 } },
    { id: 'marinara', name: 'Marinara sauce', unit: 'g', product: { name: 'Marinara sauce', label: '680 g jar', packageQty: 680, priceCents: 249 } },
    { id: 'salsa', name: 'Salsa', unit: 'g', product: { name: 'Medium salsa', label: '454 g jar', packageQty: 454, priceCents: 249 } },
    { id: 'cheese', name: 'Shredded cheese', unit: 'g', product: { name: 'Shredded cheddar', label: '454 g bag', packageQty: 454, priceCents: 429 } },
    { id: 'onion', name: 'Yellow onion', unit: 'count', product: { name: 'Yellow onions', label: 'bag of 3', packageQty: 3, priceCents: 249 } },
    { id: 'carrots', name: 'Carrots', unit: 'g', product: { name: 'Carrots', label: '907 g bag', packageQty: 907, priceCents: 129 } },
    { id: 'frozen-veg', name: 'Frozen mixed vegetables', unit: 'g', product: { name: 'Frozen mixed vegetables', label: '340 g bag', packageQty: 340, priceCents: 129 } },
    { id: 'soy-sauce', name: 'Soy sauce', unit: 'ml', product: { name: 'Soy sauce', label: '296 ml bottle', packageQty: 296, priceCents: 199 } },
    { id: 'chili-seasoning', name: 'Chili seasoning', unit: 'count', product: { name: 'Chili seasoning packet', label: '1 packet', packageQty: 1, priceCents: null } },
  ],
  recipes: [
    {
      id: 'chicken-rice-bowls', name: 'Chicken & black bean rice bowls', servings: 4,
      ingredients: [
        { ingredientId: 'chicken-breast', qty: 700 },
        { ingredientId: 'rice', qty: 300 },
        { ingredientId: 'black-beans', qty: 2 },
        { ingredientId: 'salsa', qty: 250 },
        { ingredientId: 'cheese', qty: 100 },
      ],
    },
    {
      id: 'turkey-chili', name: 'Turkey & kidney bean chili', servings: 6,
      ingredients: [
        { ingredientId: 'ground-turkey', qty: 908 },
        { ingredientId: 'kidney-beans', qty: 2 },
        { ingredientId: 'diced-tomatoes', qty: 2 },
        { ingredientId: 'onion', qty: 1 },
        { ingredientId: 'chili-seasoning', qty: 1 },
      ],
    },
    {
      id: 'egg-fried-rice', name: 'Egg fried rice with vegetables', servings: 4,
      ingredients: [
        { ingredientId: 'eggs', qty: 8 },
        { ingredientId: 'rice', qty: 300 },
        { ingredientId: 'frozen-veg', qty: 340 },
        { ingredientId: 'soy-sauce', qty: 45 },
      ],
    },
    {
      id: 'turkey-pasta', name: 'Turkey marinara pasta', servings: 4,
      ingredients: [
        { ingredientId: 'ground-turkey', qty: 454 },
        { ingredientId: 'pasta', qty: 454 },
        { ingredientId: 'marinara', qty: 680 },
        { ingredientId: 'cheese', qty: 100 },
      ],
    },
    {
      id: 'bean-quesadillas', name: 'Black bean & cheese quesadillas', servings: 4,
      ingredients: [
        { ingredientId: 'tortillas', qty: 8 },
        { ingredientId: 'black-beans', qty: 1 },
        { ingredientId: 'cheese', qty: 200 },
        { ingredientId: 'salsa', qty: 150 },
      ],
    },
    {
      id: 'lentil-soup', name: 'Lentil, carrot & tomato soup', servings: 6,
      ingredients: [
        { ingredientId: 'lentils', qty: 454 },
        { ingredientId: 'carrots', qty: 300 },
        { ingredientId: 'onion', qty: 1 },
        { ingredientId: 'diced-tomatoes', qty: 1 },
      ],
    },
    {
      id: 'breakfast-wraps', name: 'Egg & salsa breakfast wraps', servings: 2,
      ingredients: [
        { ingredientId: 'eggs', qty: 6 },
        { ingredientId: 'tortillas', qty: 4 },
        { ingredientId: 'cheese', qty: 60 },
        { ingredientId: 'salsa', qty: 100 },
      ],
    },
  ],
};

export const defaultPantry = { rice: 1000, eggs: 12, 'chicken-breast': 900 };
