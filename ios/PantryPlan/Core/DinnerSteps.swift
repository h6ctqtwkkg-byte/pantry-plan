import Foundation

/// Cooking steps for the pilot dinners. They name temperatures where food safety needs one.
func sundayCookingSteps(_ recipeID: String) -> [String] {
    if let mine = SundayPilot.householdDinners.first(where: { $0.id == recipeID }) {
        return mine.steps.isEmpty ? ["Make \(mine.name) the way your household does. You can add steps in Who’s eating, under Your dinners."] : mine.steps
    }
    switch recipeID {
    case "fajitas":
        return ["Heat the oven to 425°F. Slice the bell peppers and onion. On a separate board, slice thawed chicken into thin strips.",
                "Toss the chicken and vegetables with oil and taco seasoning on a sheet pan. Spread in one layer. Roast, turning once, until the vegetables are tender and the chicken reaches 165°F in the thickest piece.",
                "Warm the tortillas. Fill with the chicken and vegetables, then finish with cheese and salsa."]
    case "burrito-bowls":
        return ["Cook the rice according to the package. Cut thawed chicken into bite-size pieces on a separate board.",
                "Heat the oil in a skillet over medium-high heat. Add chicken and taco seasoning. Cook, turning, until the thickest piece reaches 165°F.",
                "Drain the beans. Add the beans, corn and a splash of water to the skillet and stir until hot. Serve over rice with cheese and salsa."]
    case "fried-rice":
        return ["Cook the rice according to the package. While it cooks, slice the green onions and beat the eggs.",
                "Heat half the oil in a large skillet. Scramble the eggs until set, then move them to a plate.",
                "Add the remaining oil and frozen vegetables. Cook the vegetables according to their package. Add the cooked rice and soy sauce, toss until hot, then fold in the eggs and green onions."]
    case "quesadillas":
        return ["Drain and lightly mash the beans. Cook the frozen corn according to its package and drain it.",
                "Scatter beans, corn and cheese over half of each tortilla, then fold it closed.",
                "Heat a dry skillet over medium heat. Toast the folded tortillas on both sides until golden and the cheese has melted. Cut into wedges and serve with salsa."]
    case "turkey-penne":
        return ["Bring a pot of water to a boil. Cook the penne following the package directions, then drain.",
                "Meanwhile, heat the oil in a skillet. Brown the ground turkey, breaking it up, until it reaches 165°F.",
                "Stir the marinara into the turkey and simmer until hot. Toss with penne and sprinkle with cheese."]
    case "sausage-rice":
        return ["Cook the rice according to the package. Dice the onion and pepper. Slice the smoked sausage.",
                "Heat the oil in a deep skillet. Cook the onion and pepper until softened. Add the sausage and follow its package directions for heating or cooking.",
                "Drain the kidney beans. Stir them in with Cajun seasoning and a splash of water. Simmer until hot, then serve over rice."]
    default: return moreDinnerSteps[recipeID] ?? widerPantrySteps[recipeID] ?? ExtraSampleDinners.steps[recipeID] ?? []
    }
}

/// Steps for the dinners added November 19, 2026. Like the first six, they're unvalidated samples
/// in plain words, with a safe temperature wherever meat or eggs need one (USDA: poultry and ground
/// turkey 165°F, ground beef 160°F; smoked sausage is precooked and only needs heating through).
let moreDinnerSteps: [String: [String]] = [
    "chicken-quesadillas": [
        "Slice the pepper and onion. On a separate board, cut thawed chicken into small pieces.",
        "Heat the oil in a skillet. Cook the chicken, pepper and onion, stirring, until the chicken reaches 165°F in the thickest piece.",
        "Fill half of each tortilla with the chicken mix and cheese, fold, and toast in a dry skillet until golden on both sides. Serve with salsa.",
    ],
    "cajun-chicken-rice": [
        "Dice the pepper and onion. On a separate board, cut thawed chicken into bite-size pieces and toss with the Cajun seasoning.",
        "Heat the oil in a large skillet with a lid. Brown the chicken, then add the pepper and onion and cook 3 minutes.",
        "Stir in the rice and the water its package calls for. Cover and simmer until the rice is tender and the chicken reaches 165°F.",
    ],
    "chicken-broccoli": [
        "Cook the rice according to the package. Cut thawed chicken into thin strips on a separate board. Slice the green onions.",
        "Heat the oil in a large skillet over medium-high heat. Cook the chicken until it reaches 165°F, then move it to a plate.",
        "Cook the frozen broccoli in the skillet with a splash of water until hot. Add the chicken and soy sauce, toss, and serve over rice with green onions.",
    ],
    "chicken-penne": [
        "Bring a pot of water to a boil and cook the penne following the package, then drain.",
        "Meanwhile, cut thawed chicken into bite-size pieces on a separate board. Heat the oil in a skillet and cook the chicken until it reaches 165°F.",
        "Stir in the marinara and simmer until hot. Toss with the penne and top with cheese.",
    ],
    "chicken-potatoes": [
        "Heat the oven to 425°F. Cut the potatoes into 1-inch pieces. Slice the pepper and onion. On a separate board, cut thawed chicken into chunks.",
        "Toss everything with the oil and Cajun seasoning on a sheet pan and spread in one layer.",
        "Roast about 30 minutes, stirring once, until the potatoes are tender and the chicken reaches 165°F.",
    ],
    "chicken-fried-rice": [
        "Cook the rice according to the package. Cut thawed chicken into small pieces on a separate board. Beat the eggs and slice the green onions.",
        "Heat half the oil in a large skillet. Cook the chicken until it reaches 165°F, then move it to a plate. Scramble the eggs until set and add them to the plate.",
        "Add the remaining oil and the frozen vegetables, cooking them according to their package. Add the rice and soy sauce, toss until hot, then fold in the chicken, eggs and green onions.",
    ],
    "turkey-tacos": [
        "Dice the onion. Heat the oil in a skillet and cook the onion 3 minutes.",
        "Add the ground turkey and cook, breaking it up, until it reaches 165°F. Stir in the taco seasoning and a splash of water and simmer 2 minutes.",
        "Warm the tortillas. Fill with the turkey, cheese and salsa.",
    ],
    "turkey-chili": [
        "Dice the onion. Heat the oil in a pot and cook the onion 3 minutes.",
        "Add the ground turkey and cook, breaking it up, until it reaches 165°F. Stir in the taco seasoning.",
        "Drain and rinse the beans. Add the beans and the diced tomatoes with their juice. Simmer 15 minutes, stirring now and then. Serve topped with cheese.",
    ],
    "spaghetti-meat-sauce": [
        "Bring a pot of water to a boil and cook the spaghetti following the package, then drain.",
        "Meanwhile, dice the onion. Heat the oil in a skillet, cook the onion 3 minutes, then add the ground beef and cook, breaking it up, until it reaches 160°F.",
        "Stir in the marinara and simmer 5 minutes. Serve over the spaghetti.",
    ],
    "beef-tacos": [
        "Cook the ground beef in a skillet, breaking it up, until it reaches 160°F. Pour off extra fat.",
        "Stir in the taco seasoning and a splash of water and simmer 2 minutes.",
        "Warm the tortillas. Fill with the beef, cheese and salsa.",
    ],
    "beef-potato-skillet": [
        "Cut the potatoes into small cubes and dice the onion. Heat the oil in a large skillet with a lid and cook the potatoes, covered, stirring now and then, until tender, about 15 minutes.",
        "Push the potatoes aside. Add the onion and ground beef and cook, breaking it up, until the beef reaches 160°F.",
        "Stir in the frozen corn and taco seasoning with a splash of water until hot. Top with cheese, cover a minute to melt, and serve.",
    ],
    "beef-broccoli": [
        "Cook the rice according to the package. Slice the green onions.",
        "Cook the ground beef in a large skillet, breaking it up, until it reaches 160°F. Pour off extra fat.",
        "Add the frozen broccoli and a splash of water and cook until hot. Stir in the soy sauce and serve over rice with green onions.",
    ],
    "bean-rice-bowls": [
        "Cook the rice according to the package.",
        "Drain and rinse the beans. Warm the beans and frozen corn in a pot with a splash of water until hot.",
        "Serve the beans and corn over rice, topped with cheese and salsa.",
    ],
    "egg-bean-tacos": [
        "Drain the beans and warm them in a small pot. Beat the eggs.",
        "Heat the oil in a skillet over medium-low heat. Scramble the eggs until set with no liquid egg left.",
        "Warm the tortillas. Fill with eggs, beans, cheese and salsa.",
    ],
    "loaded-potatoes": [
        "Scrub the potatoes and prick them with a fork. Microwave 5 minutes per potato, turning halfway, or bake at 400°F for about an hour, until soft in the middle.",
        "Drain and rinse the beans and warm them in a small pot. Slice the green onions.",
        "Split the potatoes open and top with beans, cheese, salsa and green onions.",
    ],
    "potato-egg-hash": [
        "Cut the potatoes into small cubes. Dice the pepper and onion. Beat the eggs.",
        "Heat the oil in a large skillet with a lid. Cook the potatoes, covered, stirring now and then, about 12 minutes. Add the pepper and onion and cook until the potatoes are tender and browned.",
        "Pour in the eggs and stir gently until set with no liquid egg left. Top with cheese.",
    ],
    "sausage-potatoes": [
        "Heat the oven to 425°F. Cut the potatoes into 1-inch pieces. Slice the peppers, onion and smoked sausage.",
        "Toss the potatoes, peppers and onion with the oil on a sheet pan and roast 15 minutes.",
        "Add the sausage, stir, and roast about 15 minutes more, until the potatoes are tender and the sausage is hot.",
    ],
    "sausage-penne": [
        "Bring a pot of water to a boil and cook the penne following the package, then drain.",
        "Meanwhile, dice the onion and slice the smoked sausage. Heat the oil in a skillet and brown the sausage and onion.",
        "Add the diced tomatoes with their juice and the Cajun seasoning and simmer 5 minutes. Toss with the penne and top with cheese.",
    ],
    "turkey-spaghetti": [
        "Bring a pot of water to a boil and cook the spaghetti following the package, then drain.",
        "Meanwhile, heat the oil in a skillet and cook the ground turkey, breaking it up, until it reaches 165°F.",
        "Stir in the marinara and diced tomatoes and simmer 5 minutes. Serve over the spaghetti with cheese.",
    ],
]

/// Steps for the eighteen dinners added later on November 19, 2026. USDA temperatures: chicken 165°F,
/// ground beef 160°F, ground turkey 165°F, fish 145°F; precooked meatballs are reheated to 165°F.
let widerPantrySteps: [String: [String]] = [
    "bbq-chicken-sweet-potatoes": [
        "Heat the oven to 425°F. Cut the sweet potatoes into 1-inch pieces and toss with half the oil on a sheet pan.",
        "Roast 10 minutes. Add the thawed chicken thighs and the frozen green beans tossed with the rest of the oil, then brush the chicken with half the BBQ sauce.",
        "Roast about 20 minutes more, until the chicken reaches 165°F. Brush with the rest of the sauce and serve.",
    ],
    "teriyaki-chicken": [
        "Cook the rice according to the package. Cut the thawed chicken thighs into bite-size pieces on a separate board.",
        "Heat the oil in a large skillet over medium-high heat. Cook the chicken, stirring, until it reaches 165°F.",
        "Add the frozen vegetables and a splash of water and cook until hot. Stir in the teriyaki sauce and serve over rice.",
    ],
    "garlic-butter-tilapia": [
        "Cook the rice according to the package. Heat the oven to 400°F. Mince the garlic and melt it with the butter.",
        "Lay the thawed tilapia on a baking dish, spoon the garlic butter over it, and bake 12 to 15 minutes until it reaches 145°F and flakes easily.",
        "Meanwhile, cook the frozen green beans according to the package. Serve the fish with rice and green beans.",
    ],
    "fish-tacos": [
        "Pat the thawed tilapia dry and rub with the taco seasoning.",
        "Heat the oil in a skillet over medium-high heat. Cook the fish 3 to 4 minutes a side until it reaches 145°F and flakes, then break it into pieces.",
        "Warm the tortillas. Fill with fish, salsa and a spoon of sour cream.",
    ],
    "meatball-spaghetti": [
        "Bring a pot of water to a boil and cook the spaghetti following the package, then drain.",
        "Meanwhile, simmer the frozen meatballs in the marinara in a covered pan, stirring now and then, until they reach 165°F, about 15 minutes.",
        "Serve the meatballs and sauce over the spaghetti with parmesan.",
    ],
    "bbq-meatball-sliders": [
        "Simmer the frozen meatballs in the BBQ sauce in a covered pan, stirring now and then, until they reach 165°F, about 15 minutes.",
        "Meanwhile, cook the frozen green beans according to the package.",
        "Split the buns, add the meatballs and some sauce, and top with mozzarella. Serve with the green beans.",
    ],
    "burgers-potatoes": [
        "Heat the oven to 425°F. Cut the potatoes into wedges, toss with half the oil, and roast about 30 minutes, turning once, until golden.",
        "Shape the ground beef into patties a little wider than the buns. Cook in a skillet with the rest of the oil until they reach 160°F, about 4 minutes a side.",
        "Top the burgers with cheese for the last minute. Serve on the buns with the potatoes.",
    ],
    "bbq-beef-sandwiches": [
        "Dice the onion. Cook it with the ground beef in a skillet, breaking the beef up, until it reaches 160°F. Pour off extra fat.",
        "Stir in the BBQ sauce and simmer 5 minutes.",
        "Meanwhile, cook the frozen vegetables according to the package. Serve the beef on the buns with the vegetables.",
    ],
    "tuna-casserole": [
        "Heat the oven to 375°F. Cook the macaroni following the package, but 2 minutes less, then drain.",
        "Drain the tuna. Stir together the macaroni, tuna, soup, frozen peas and carrots and half the cheese with a splash of water.",
        "Spread in a baking dish, top with the rest of the cheese, and bake until the center reaches 165°F, about 20 minutes.",
    ],
    "chicken-broccoli-mac": [
        "Cook the macaroni following the package. Add the frozen broccoli for the last 3 minutes, then drain.",
        "Meanwhile, cut the thawed chicken into small pieces on a separate board and cook in the butter until it reaches 165°F.",
        "Add the macaroni, broccoli, broth and cheese to the chicken and stir over low heat until creamy.",
    ],
    "bean-burritos": [
        "Cook the rice according to the package. Warm the refried beans in a small pot.",
        "Warm the tortillas. Spread beans down the middle of each, then add rice, cheese and salsa.",
        "Roll them up. For crisp burritos, toast them seam side down in a dry skillet.",
    ],
    "bacon-potato-skillet": [
        "Cut the potatoes into small cubes and dice the onion. Cook the bacon in a large skillet until crisp, then chop it.",
        "Cook the potatoes in the bacon fat, covered, stirring now and then, about 15 minutes. Add the onion and cook until the potatoes are tender.",
        "Beat the eggs, pour them in and stir until set with no liquid egg left. Top with the bacon and cheese.",
    ],
    "chicken-vegetable-soup": [
        "Dice the onion and mince the garlic. Cut the thawed chicken into small pieces on a separate board.",
        "Heat the oil in a pot and cook the onion and garlic 3 minutes. Add the chicken and broth, bring to a boil, and simmer 10 minutes.",
        "Add the frozen vegetables and macaroni and simmer about 8 minutes, until the pasta is tender and the chicken has reached 165°F.",
    ],
    "garlic-butter-chicken-penne": [
        "Bring a pot of water to a boil and cook the penne following the package. Add the frozen broccoli for the last 3 minutes, then drain.",
        "Meanwhile, mince the garlic. Cut the thawed chicken into bite-size pieces on a separate board and cook in the butter until it reaches 165°F, adding the garlic for the last minute.",
        "Toss the penne and broccoli with the chicken and parmesan.",
    ],
    "creamy-chicken-rice": [
        "Heat the oven to 375°F. Stir together the dry rice, soup, broth and frozen vegetables in a baking dish.",
        "Lay the thawed chicken thighs on top, cover tightly with foil, and bake about 50 minutes.",
        "Uncover and check that the rice is tender and the chicken has reached 165°F. Rest 5 minutes before serving.",
    ],
    "baked-turkey-penne": [
        "Heat the oven to 400°F. Cook the penne following the package, then drain.",
        "Meanwhile, heat the oil in a skillet and cook the ground turkey, breaking it up, until it reaches 165°F. Stir in the marinara.",
        "Mix the penne and sauce in a baking dish, top with mozzarella and parmesan, and bake until the center reaches 165°F, about 15 minutes.",
    ],
    "bacon-mac": [
        "Cook the bacon in a skillet until crisp, then chop it.",
        "Cook the macaroni following the package and drain, keeping a little of the water.",
        "Stir the butter, cheese and sour cream into the hot macaroni with a splash of the water until creamy. Top with the bacon.",
    ],
    "sweet-potato-tacos": [
        "Heat the oven to 425°F. Cut the sweet potatoes into small cubes, toss with the oil and taco seasoning, and roast about 25 minutes, until tender.",
        "Drain and rinse the beans and warm them in a small pot.",
        "Warm the tortillas. Fill with sweet potatoes, beans, salsa and sour cream.",
    ],
]
