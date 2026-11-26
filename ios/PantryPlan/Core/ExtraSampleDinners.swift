import Foundation

/// Editorial recipes for two people using the same groceries and package units as the starter catalog.
enum ExtraSampleDinners {
    private struct Entry {
        let recipe: Recipe
        let details: DinnerDetails
        let steps: [String]
        let style: String

        init(_ id: String, _ name: String, _ style: String, _ minutes: Int, _ description: String,
             family: Bool = false, onePan: Bool = false, _ amounts: [(String, Int)], _ steps: [String]) {
            recipe = Recipe(id: id, name: name, servings: 2,
                            ingredients: amounts.map { RecipeItem(ingredientId: $0.0, qty: $0.1) })
            details = DinnerDetails(minutes: minutes, description: description, familyDinner: family, onePan: onePan)
            self.steps = steps
            self.style = style
        }
    }

    private static let entries: [Entry] = [
        .init("tuna-melts", "Open-faced tuna melts", "sandwich", 15,
              "Toasted buns with creamy tuna, scallions and bubbly cheese.", family: true, onePan: true,
              [("tuna", 2), ("hamburger-buns", 2), ("sour-cream", 42), ("green-onions", 2), ("cheese", 57)], [
            "Heat the oven broiler. Split the buns and put them cut side up on a broiler-safe metal pan. Toast briefly, watching closely.",
            "Drain the tuna and slice the green onions. Mix the tuna, sour cream and onions, then spread over the four bun halves.",
            "Top with cheese and broil until melted and bubbling, watching closely. Serve warm.",
        ]),
        .init("bbq-chicken-sliders", "Pulled BBQ chicken sliders", "sandwich", 30,
              "Tender shredded chicken and warm BBQ sauce on toasted buns.", family: true, onePan: true,
              [("chicken-thighs", 340), ("bbq-sauce", 130), ("hamburger-buns", 4), ("onion", 1), ("oil", 10)], [
            "Slice the onion. Heat the oil in a skillet with a lid and soften the onion over medium heat.",
            "Add thawed chicken thighs, the BBQ sauce and a splash of water. Cover and simmer gently, turning the thighs once, until they reach 165°F.",
            "Shred the chicken with two forks and stir it through the sauce. Serve on the buns.",
        ]),
        .init("broccoli-cheddar-rice", "One-pot broccoli cheddar rice", "rice", 30,
              "Soft rice and broccoli finished with a handful of melted cheddar.", family: true, onePan: true,
              [("rice", 150), ("broccoli", 340), ("cheese", 113), ("butter", 14), ("garlic", 2)], [
            "Mince the garlic. Melt the butter in a saucepan with a lid and stir in the garlic for 30 seconds.",
            "Add the rice and the water its package directs. Cover and simmer until almost tender, then add the frozen broccoli. Continue until the broccoli is steaming hot and the rice is tender. Add a splash of water if needed.",
            "Turn off the heat. Stir in the cheese until melted, then let the rice stand for a minute before serving.",
        ]),
        .init("tomato-eggs", "Eggs in garlicky tomato sauce", "eggs", 25,
              "Eggs simmered in tomatoes and peppers with crisp bread for dipping.", onePan: true,
              [("eggs", 4), ("diced-tomatoes", 1), ("pepper", 1), ("garlic", 2), ("cajun-seasoning", 3), ("oil", 15), ("hamburger-buns", 2)], [
            "Dice the bell pepper and mince the garlic. Heat the oil in a skillet and soften the pepper. Stir in the garlic and seasoning for 30 seconds.",
            "Pour in the tomatoes with their juice and simmer uncovered until slightly thickened. Make four wells in the sauce and crack one egg into each.",
            "Cover and cook gently until both the whites and yolks are firm. Serve with split buns for dipping.",
        ]),
        .init("black-bean-burgers", "Black bean burgers", "sandwich", 30,
              "Crisp-edged black bean patties with cheese and salsa.", family: true, onePan: true,
              [("black-beans", 425), ("eggs", 1), ("hamburger-buns", 3), ("taco-seasoning", 7), ("oil", 15), ("cheese", 57), ("salsa", 57)], [
            "Crumble one bun into fine crumbs. Drain and rinse the beans, then pat them very dry and mash them in a bowl.",
            "Beat in the egg and seasoning. Mix in the crumbs and form two firm patties. Let them sit for 5 minutes so the crumbs absorb moisture.",
            "Heat the oil in a nonstick skillet. Cook the patties on both sides until crisp and 160°F in the center. Top with cheese and serve on the remaining buns with salsa.",
        ]),
        .init("turkey-stuffed-peppers", "Turkey and rice stuffed peppers", "bake", 50,
              "Roasted pepper halves filled with turkey, tomato rice and melted cheese.", family: true,
              [("pepper", 2), ("ground-turkey", 227), ("rice", 93), ("marinara", 227), ("mozzarella", 57), ("oil", 15)], [
            "Heat the oven to 400°F and cook the rice according to its package. Halve the peppers lengthwise, remove the seeds and roast cut side up for 15 minutes.",
            "Heat the oil in a skillet. Cook the turkey, breaking it up, until it reaches 165°F. Stir in the rice and marinara.",
            "Spoon the filling into the peppers and top with mozzarella. Bake until the peppers are tender and the cheese is melted, about 15 minutes more.",
        ]),
        .init("taco-baked-potatoes", "Taco beef baked potatoes", "tex-mex", 25,
              "Fluffy potatoes piled with taco beef, salsa and sour cream.", family: true,
              [("potatoes", 550), ("ground-beef", 227), ("taco-seasoning", 14), ("salsa", 85), ("cheese", 57), ("sour-cream", 42)], [
            "Scrub the potatoes and pierce with a fork. Microwave on a plate, turning halfway, until a knife slides through the centers. Start with 8 minutes for two medium potatoes and add time as needed.",
            "Brown the beef in a skillet, breaking it up, until it reaches 160°F. Drain any excess fat, then stir in the seasoning and a splash of water.",
            "Split the potatoes and fluff the flesh with a fork. Spoon over the beef and finish with cheese, salsa and sour cream.",
        ]),
        .init("parmesan-fish-bites", "Crispy parmesan fish bites", "bake", 30,
              "Oven-crisp bites of tilapia with green beans on the side.", family: true,
              [("tilapia", 340), ("hamburger-buns", 1), ("parmesan", 28), ("eggs", 1), ("oil", 15), ("green-beans", 227)], [
            "Heat the oven to 425°F and lightly oil a sheet pan. Break the bun into fine crumbs and mix with parmesan in a shallow bowl. Beat the egg in a separate bowl.",
            "Pat the thawed fish dry and cut into thick strips. Dip in egg, then crumbs. Arrange the fish in one layer on the pan and discard leftover coating.",
            "Bake until crisp and the fish reaches 145°F. Cook the green beans according to their package and serve alongside.",
        ]),
        .init("egg-cheese-sandwiches", "Egg and cheese sandwiches", "sandwich", 15,
              "Soft scrambled eggs and melted cheese on buttery toasted buns.", family: true, onePan: true,
              [("eggs", 6), ("hamburger-buns", 2), ("cheese", 57), ("butter", 14), ("green-onions", 2)], [
            "Thinly slice the green onions and beat the eggs. Split the buns and toast them cut side down in half the butter.",
            "Melt the remaining butter over medium-low heat. Add the eggs and stir slowly until set with no liquid egg left.",
            "Fold in the green onions and cheese. Spoon the eggs onto the buns and serve while hot.",
        ]),
        .init("tomato-bean-minestrone", "Tomato and bean minestrone", "soup", 35,
              "A hearty tomato broth with beans, vegetables and small pasta.", family: true, onePan: true,
              [("diced-tomatoes", 1), ("kidney-beans", 1), ("elbows", 85), ("mixed-veg", 227), ("onion", 1), ("garlic", 2), ("oil", 15), ("parmesan", 28)], [
            "Dice the onion and mince the garlic. Soften the onion in the oil in a soup pot, then stir in the garlic for 30 seconds.",
            "Add the tomatoes with their juice and about three cans of water. Bring to a boil and add the macaroni, frozen vegetables and drained beans.",
            "Simmer until the pasta is tender and the vegetables are steaming hot. Taste, adjust the thickness with water and serve with parmesan.",
        ]),
        .init("warm-tuna-potato-salad", "Warm tuna, potato and green bean salad", "salad", 25,
              "Tender potatoes and green beans tossed with tuna, scallions and creamy dressing.",
              [("tuna", 2), ("potatoes", 454), ("green-beans", 227), ("green-onions", 2), ("sour-cream", 57), ("garlic", 1)], [
            "Cut the potatoes into bite-size pieces and boil until tender. Cook the green beans according to the package. Drain both well.",
            "Drain the tuna and flake it. Slice the green onions and finely mince the garlic. Stir the garlic and onions into the sour cream.",
            "Toss the warm potatoes and beans gently with the dressing and tuna. Serve right away.",
        ]),
        .init("turkey-mini-meatloaves", "Mini turkey meatloaves", "bake", 40,
              "Tender individual turkey loaves with a barbecue glaze and green beans.", family: true,
              [("ground-turkey", 340), ("eggs", 1), ("hamburger-buns", 1), ("bbq-sauce", 85), ("green-beans", 227), ("oil", 10)], [
            "Heat the oven to 400°F and oil a rimmed sheet pan. Rub the bun into fine crumbs and mix with the egg and half the BBQ sauce.",
            "Mix in the turkey gently, then shape into two small loaves on the pan. Bake until their centers reach 165°F.",
            "Brush with the remaining sauce and return to the oven for 2 minutes. Cook the green beans according to the package and serve alongside.",
        ]),
        .init("crispy-chicken-tenders", "Crispy baked chicken tenders", "bake", 35,
              "Crunchy chicken tenders with roasted sweet potato wedges.", family: true,
              [("chicken", 340), ("hamburger-buns", 2), ("eggs", 1), ("parmesan", 28), ("sweet-potatoes", 454), ("oil", 30)], [
            "Heat the oven to 425°F. Cut the sweet potatoes into wedges and toss with half the oil. Start them roasting on a sheet pan.",
            "Break the buns into fine crumbs and mix with parmesan. On a separate board, slice thawed chicken into strips. Dip in beaten egg, then crumbs, and discard any unused coating.",
            "Put the chicken on a second oiled sheet pan. Bake until crisp and 165°F in the thickest strip. Serve with the tender sweet potatoes.",
        ]),
        .init("chicken-corn-chowder", "Chicken and corn chowder", "soup", 40,
              "A creamy pot of chicken, sweet corn and soft potatoes.", family: true, onePan: true,
              [("chicken", 227), ("corn", 227), ("potatoes", 340), ("onion", 1), ("chicken-broth", 473), ("sour-cream", 85), ("butter", 14)], [
            "Dice the onion and potatoes. On a separate board, cut thawed chicken into small pieces. Melt the butter in a pot and soften the onion.",
            "Add the broth, chicken and potatoes. Simmer until the potatoes are tender and the thickest piece of chicken reaches 165°F. Add the corn and cook until steaming hot.",
            "Turn off the heat. Whisk a little hot broth into the sour cream, then stir it into the pot and serve.",
        ]),
        .init("beef-vegetable-soup", "Beef and vegetable soup", "soup", 35,
              "A filling tomato soup with ground beef, potatoes and mixed vegetables.", family: true, onePan: true,
              [("ground-beef", 227), ("potatoes", 340), ("mixed-veg", 227), ("diced-tomatoes", 1), ("onion", 1), ("garlic", 2)], [
            "Dice the onion and potatoes, and mince the garlic. In a soup pot, brown the beef with the onion, breaking up the beef until it reaches 160°F.",
            "Pour off excess fat. Stir in the garlic, potatoes, tomatoes with their juice and about two cans of water. Simmer until the potatoes are nearly tender.",
            "Add the frozen vegetables and simmer until the vegetables are hot and the potatoes are soft. Add more water if the soup is too thick.",
        ]),
        .init("chicken-parm-sandwiches", "Chicken parmesan sandwiches", "sandwich", 30,
              "Pan-seared chicken with warm marinara and mozzarella on toasted buns.", family: true, onePan: true,
              [("chicken", 340), ("hamburger-buns", 2), ("marinara", 227), ("mozzarella", 85), ("parmesan", 28), ("oil", 15)], [
            "Split and toast the buns in a dry skillet. On a separate board, slice the thawed chicken horizontally into even cutlets.",
            "Heat the oil in the skillet and sear the cutlets on both sides until they reach 165°F in the thickest piece.",
            "Add marinara around the cutlets, cover the chicken with mozzarella and parmesan, then cover the skillet until the cheese melts. Serve on the toasted buns.",
        ]),
        .init("sheet-pan-bean-nachos", "Sheet-pan black bean nachos", "tex-mex", 25,
              "Homemade tortilla chips layered with black beans, corn and melted cheese.", family: true, onePan: true,
              [("tortillas", 6), ("oil", 20), ("black-beans", 425), ("corn", 142), ("cheese", 113), ("salsa", 113), ("sour-cream", 57)], [
            "Heat the oven to 400°F. Cut the tortillas into wedges, brush lightly with oil and bake in a single layer until crisp. Flip once and work in batches if needed.",
            "Drain the black beans and cook the frozen corn according to its package. Spread the chips over the pan and top with beans, corn and cheese.",
            "Return the pan to the oven until the cheese is bubbly. Finish with salsa and sour cream.",
        ]),
        .init("tuna-rice-patties", "Tuna and scallion rice cakes", "rice", 30,
              "Crisp-edged patties of tuna, rice and scallions with a creamy dip.",
              [("tuna", 2), ("rice", 93), ("eggs", 2), ("green-onions", 2), ("oil", 15), ("sour-cream", 57)], [
            "Cook the rice according to its package. Let it steam off briefly so it is dry and just warm. Drain the tuna well and slice the green onions.",
            "Mix the rice with the tuna, scallions and beaten eggs. Pack the mixture tightly into small, thin patties.",
            "Heat the oil in a nonstick skillet. Cook the patties in batches, turning once, until both sides are crisp and the centers are 160°F. Serve with sour cream.",
        ]),
        .init("broccoli-cheddar-potatoes", "Broccoli cheddar baked potatoes", "potato", 20,
              "Fluffy potatoes filled with broccoli, sour cream and melted cheese.", family: true,
              [("potatoes", 550), ("broccoli", 227), ("cheese", 113), ("sour-cream", 57), ("green-onions", 2)], [
            "Scrub the potatoes and prick them with a fork. Microwave, turning halfway, until tender in the center. Start with 8 minutes for two medium potatoes and add time as needed.",
            "Cook the broccoli according to its package, drain well and chop it. Slice the green onions.",
            "Split the potatoes, fluff the flesh with a fork and fill with broccoli and cheese. Microwave briefly to melt, then top with sour cream and scallions.",
        ]),
        .init("cheddar-turkey-burgers", "Cheddar turkey burgers", "sandwich", 25,
              "Juicy turkey patties with cheddar and a side of green beans.", family: true,
              [("ground-turkey", 340), ("hamburger-buns", 2), ("cheese", 57), ("green-beans", 227), ("green-onions", 2), ("oil", 15)], [
            "Finely slice the green onions and gently mix them into the turkey. Form two even patties slightly wider than the buns.",
            "Heat the oil in a skillet. Cook the turkey patties, turning once, until they reach 165°F. Top with cheese and cover briefly to melt.",
            "Cook the green beans according to their package. Serve the turkey burgers on the buns with the beans alongside.",
        ]),
        .init("one-pot-parmesan-pasta", "One-pot parmesan and pea pasta", "pasta", 25,
              "Creamy garlic parmesan macaroni with peas and carrots.", family: true, onePan: true,
              [("elbows", 170), ("peas-carrots", 170), ("parmesan", 57), ("sour-cream", 42), ("garlic", 2), ("butter", 14)], [
            "Boil the macaroni in a saucepan. Add the frozen peas and carrots early enough to cook for the time on their package. Save a cup of cooking water and drain.",
            "Mince the garlic. Melt the butter in the same pan and stir in the garlic for 30 seconds. Return the macaroni and vegetables to the pan.",
            "Take the pan off the heat and stir in sour cream and parmesan. Add the reserved water a splash at a time until creamy.",
        ]),
        .init("beef-bean-chili", "Beef and black bean chili", "soup", 35,
              "A thick tomato chili with beef, black beans and a cool spoon of sour cream.", family: true, onePan: true,
              [("ground-beef", 227), ("black-beans", 425), ("diced-tomatoes", 1), ("onion", 1), ("taco-seasoning", 14), ("sour-cream", 57)], [
            "Dice the onion. Cook it with the beef in a pot, breaking up the beef until it reaches 160°F. Pour off any excess fat.",
            "Stir in the seasoning, tomatoes with their juice and drained black beans. Add a splash of water and simmer until thick, about 15 minutes.",
            "Taste and serve each bowl with a spoonful of sour cream.",
        ]),
        .init("sausage-white-rice-soup", "Smoked sausage and vegetable rice soup", "soup", 35,
              "Smoky sausage, vegetables and tender rice in a tomato broth.", onePan: true,
              [("sausage", 227), ("rice", 93), ("diced-tomatoes", 1), ("green-beans", 170), ("onion", 1), ("chicken-broth", 473), ("oil", 10)], [
            "Dice the onion. Slice the smoked sausage, then brown it with the onion and oil in a soup pot.",
            "Add the tomatoes with their juice, broth and rice. Cover loosely and simmer until the rice is nearly tender.",
            "Stir in the green beans and cook until steaming hot. Follow the sausage package’s heating directions. Add water if the broth gets too thick.",
        ]),
        .init("turkey-bean-enchiladas", "Turkey and bean enchiladas", "tex-mex", 40,
              "Soft tortillas filled with turkey and beans, baked under salsa and cheese.", family: true,
              [("ground-turkey", 227), ("black-beans", 212), ("tortillas", 6), ("salsa", 227), ("cheese", 113), ("taco-seasoning", 7), ("oil", 10)], [
            "Heat the oven to 400°F. Heat the oil in a skillet and cook the turkey, breaking it up, until it reaches 165°F. Stir in the seasoning and drained black beans.",
            "Warm the tortillas so they bend easily. Roll them around the filling and arrange seam side down in a baking dish with a thin layer of salsa.",
            "Top with the rest of the salsa and the cheese. Bake until bubbling and hot in the center, about 15 minutes.",
        ]),
    ]

    static let recipes = entries.map(\.recipe)
    static let details = Dictionary(uniqueKeysWithValues: entries.map { ($0.recipe.id, $0.details) })
    static let steps = Dictionary(uniqueKeysWithValues: entries.map { ($0.recipe.id, $0.steps) })
    static let styles = Dictionary(uniqueKeysWithValues: entries.map { ($0.recipe.id, $0.style) })
}
