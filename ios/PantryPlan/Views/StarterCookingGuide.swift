import SwiftUI

/// Cooking methods for the original sample dinners, separate from quantities and prices.
struct StarterCookingGuide {
    let pantryNote: String?
    let steps: [String]

    struct PantryReminder: Identifiable {
        let id: String
        let dinner: String
        let note: String
    }

    static func pantryReminders(for slots: [String], in starterRecipes: [Recipe]) -> [PantryReminder] {
        var seen = Set<String>()
        return slots.compactMap { id in
            guard seen.insert(id).inserted,
                  let recipe = starterRecipes.first(where: { $0.id == id }),
                  let note = forDinner(recipe)?.pantryNote else { return nil }
            return PantryReminder(id: id, dinner: recipe.name, note: note)
        }
    }

    static func forDinner(_ recipe: Recipe) -> Self? {
        switch recipe.baseRecipeId ?? recipe.id {
        case "egg-fried-rice":
            // Method reference: UConn Extension, Easy Vegetable Fried Rice.
            // Egg temperature: FoodSafety.gov safe minimum internal temperature chart.
            return Self(pantryNote: "Have a little cooking oil and water on hand. They aren't in the basket.", steps: [
                "Measure the listed rice while it’s dry. Cook it with water as directed on the rice package.",
                "Cook the frozen vegetables according to the bag. Drain excess water so it doesn’t pool in the skillet.",
                "Beat the eggs. Warm a little oil in a large skillet over medium heat and stir the eggs until set with no liquid egg left.",
                "Add the hot rice and vegetables. Stir in the soy sauce a little at a time and heat until the egg mixture reaches 160°F (71°C). Work in batches if the skillet is crowded."
            ])
        case "bean-quesadillas":
            // Method reference: Montana State University Extension, Black Bean Quesadilla.
            return Self(pantryNote: nil, steps: [
                "Drain and rinse the black beans, then measure the portion shown in Ingredients. Lightly mash that portion so it stays put when you flip the tortillas.",
                "Spread the beans and cheese over half of each tortilla, dividing the filling evenly. Fold the tortillas over the filling.",
                "Toast in batches in a dry skillet over medium heat. Flip when the underside is golden and cook the other side until crisp and the filling is hot and the cheese has melted.",
                "Cut into wedges and serve with the salsa."
            ])
        case "lentil-soup":
            // Method reference: University of Maryland Extension, Vegetable Lentil Soup.
            guard let lentils = recipe.ingredients.first(where: { $0.ingredientId == "lentils" }) else { return nil }
            let waterML = lentils.qty * 5
            let startingWater = (waterML + 25) / 50 * 50
            return Self(pantryNote: "Have water and any seasonings you want on hand. They aren't in the basket.", steps: [
                "Pick through the dry lentils and rinse them. Dice the listed portion of onion and cut the carrots into small pieces.",
                "Put the lentils, onion and carrots in a large pot with about \(qtyText(startingWater, .ml)) of water. Bring to a boil, then lower to a gentle simmer and partly cover.",
                "Stir occasionally and add water if needed to keep the lentils submerged. When the lentils and carrots are tender, add the listed portion of diced tomatoes with their juices and return to a simmer.",
                "Add a little hot water if you want a thinner soup. Taste and season before serving."
            ])
        case "chicken-rice-bowls":
            // Original steps. Food safety: USDA FSIS Safe Minimum Internal Temperature Chart, 165°F (74°C) for poultry.
            return Self(pantryNote: "Have water for the rice, plus a little cooking oil if your skillet tends to stick. They aren't in the basket.", steps: [
                "Measure the listed rice while it’s dry. Cook it with water as directed on the rice package.",
                "Cut the chicken into bite-size pieces. Afterward, wash your hands, knife and cutting board with hot, soapy water.",
                "Cook the chicken in a large skillet over medium-high heat, stirring now and then, with a little oil if it sticks. Work in batches if the skillet is crowded. Check the thickest pieces with a food thermometer. The chicken is done at 165°F (74°C).",
                "Drain and rinse the black beans, then warm the portion shown in Ingredients in a small pot or the microwave.",
                "Divide the rice among bowls. Top with the chicken, beans, salsa and cheese."
            ])
        case "turkey-chili":
            // Original steps. Food safety: USDA FSIS Safe Minimum Internal Temperature Chart, 165°F (74°C) for ground poultry.
            return Self(pantryNote: "Have a little water on hand in case the chili gets too thick, plus a little cooking oil if your pot tends to stick. They aren't in the basket.", steps: [
                "Dice the portion of onion shown in Ingredients.",
                "Cook the ground turkey and onion in a large pot over medium heat, breaking the turkey into crumbles. Add a little oil first if the pot sticks. Use a food thermometer to check that the turkey reaches 165°F (74°C).",
                "Drain and rinse the kidney beans. Add the listed portions of beans and diced tomatoes with their juices to the pot. Stir in the listed portion of chili seasoning.",
                "Bring to a boil, then lower the heat and simmer, stirring occasionally, until the chili is as thick as you like. Add a little water if it gets too thick."
            ])
        case "turkey-pasta":
            // Original steps. Food safety: USDA FSIS Safe Minimum Internal Temperature Chart, 165°F (74°C) for ground poultry.
            return Self(pantryNote: "Have water for the pasta, plus a little cooking oil if your skillet tends to stick. They aren't in the basket.", steps: [
                "Cook the listed pasta in a large pot of boiling water as directed on the box, then drain it.",
                "While the pasta cooks, cook the ground turkey in a large skillet over medium heat, breaking it into crumbles. Add a little oil first if the skillet sticks. Use a food thermometer to check that the turkey reaches 165°F (74°C).",
                "Stir the marinara sauce into the turkey and heat until it simmers.",
                "Toss the sauce with the drained pasta. Top each serving with some of the shredded cheese."
            ])
        case "breakfast-wraps":
            // Original steps. Scrambled eggs: cook until firm with no liquid egg left.
            return Self(pantryNote: "Have a little cooking oil on hand if your skillet tends to stick. It isn't in the basket.", steps: [
                "Beat the eggs in a bowl.",
                "Warm a nonstick skillet over medium heat, adding a little oil if needed. Add the eggs and stir gently until they’re firm with no liquid egg left.",
                "Warm the tortillas in a dry skillet or the microwave so they fold without cracking.",
                "Divide the eggs, cheese and salsa among the tortillas, then roll them up."
            ])
        default:
            return nil
        }
    }
}

struct CookingStepsSection: View {
    let guide: StarterCookingGuide
    /// Lets the dinner screen's "See cooking steps" move VoiceOver here as well as scrolling.
    var headingFocus: AccessibilityFocusState<Bool>.Binding

    /// Steps scan at the counter: a numbered disc per step, generous space between them, and the
    /// step text unchanged at full body size.
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("Cooking steps")
                .accessibilityFocused(headingFocus)
            if let pantryNote = guide.pantryNote {
                Text(pantryNote).font(.subheadline).foregroundStyle(Color.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 6)
            }
            VStack(alignment: .leading, spacing: 20) {
                ForEach(Array(guide.steps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .firstTextBaseline, spacing: 14) {
                        NumberDisc(number: index + 1)
                            .accessibilityLabel("Step \(index + 1)")
                        Text(step).font(.body).foregroundStyle(Color.ink)
                            .lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.top, 16)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.top, 28)
        .padding(.bottom, 24)
    }
}
