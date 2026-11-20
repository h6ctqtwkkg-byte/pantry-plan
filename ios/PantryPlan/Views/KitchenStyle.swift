// Shared pieces for the Plan, Shop and Cook modes: dinner color blocks, expanded small caps,
// big rounded numerals, a meter, chip buttons, store aisles and the pilot cooking steps.
import SwiftUI

/// One color block per pilot dinner, so a dinner keeps its color on every screen.
enum DinnerTone {
    static func color(_ recipeID: String) -> Color {
        switch recipeID {
        case "fajitas": return Color(light: 0xF9D77E, dark: 0x5A4614)        // corn
        case "burrito-bowls": return Color(light: 0xF6BFA8, dark: 0x5C3020)  // tomato
        case "fried-rice": return Color(light: 0xDCCDEA, dark: 0x4B3155)     // plum
        case "quesadillas": return Color(light: 0xF2D2B0, dark: 0x54391F)    // toasted tortilla
        case "turkey-penne": return Color(light: 0xF2C3CC, dark: 0x572838)   // radish
        case "sausage-rice": return Color(light: 0xE6DCCB, dark: 0x403629)  // rice
        // Added dinners share a tone with their main ingredient's family:
        // chicken = corn, beef = tomato, eggs and stir-fries = plum, beans = tortilla, turkey = radish, sausage = rice.
        case "chicken-quesadillas", "cajun-chicken-rice", "chicken-penne", "chicken-potatoes": return color("fajitas")
        case "spaghetti-meat-sauce", "beef-tacos", "beef-potato-skillet": return color("burrito-bowls")
        case "chicken-broccoli", "chicken-fried-rice", "beef-broccoli", "potato-egg-hash", "egg-bean-tacos": return color("fried-rice")
        case "bean-rice-bowls", "loaded-potatoes": return color("quesadillas")
        case "turkey-tacos", "turkey-chili", "turkey-spaghetti": return color("turkey-penne")
        case "sausage-potatoes", "sausage-penne": return color("sausage-rice")
        case "bbq-chicken-sweet-potatoes", "teriyaki-chicken", "creamy-chicken-rice", "chicken-broccoli-mac",
             "chicken-vegetable-soup", "garlic-butter-chicken-penne": return color("fajitas")
        case "burgers-potatoes", "bbq-beef-sandwiches", "meatball-spaghetti", "bbq-meatball-sliders": return color("burrito-bowls")
        case "garlic-butter-tilapia", "fish-tacos", "tuna-casserole": return color("fried-rice")
        case "bean-burritos", "sweet-potato-tacos": return color("quesadillas")
        case "baked-turkey-penne": return color("turkey-penne")
        case "bacon-potato-skillet", "bacon-mac": return color("sausage-rice")
        default:
            // Household dinners take one of the same tones, chosen steadily from their id.
            let tones = ["fajitas", "burrito-bowls", "fried-rice", "quesadillas", "turkey-penne", "sausage-rice"]
            let pick = recipeID.unicodeScalars.reduce(0) { ($0 + Int($1.value)) % tones.count }
            return HouseholdDinner.isHousehold(recipeID) ? color(tones[pick]) : Color(light: 0xE6DCCB, dark: 0x403629)
        }
    }
}

/// The cooking counter's step card: dark ink on a pale saffron card in light mode (dark text on a
/// light ground reads best in a lit kitchen), and a plain dark card in dark mode.
extension Color {
    static let cookCard = Color(light: 0xFFF3CC, dark: 0x1F1D1A)
    static let cookInk = Color(light: 0x1B1A17, dark: 0xF5F2EC, contrastLight: 0x000000, contrastDark: 0xFFFFFF)
    static let cookSecondary = Color(light: 0x5A4A1E, dark: 0xBEB8AD, contrastLight: 0x3F3312, contrastDark: 0xE2DDD4)
    /// The Back button on the card.
    static let cookQuiet = Color(light: 0xF2E3B4, dark: 0x34322E)
}

extension Font {
    /// Expanded heavy small caps for section labels.
    static let kicker = Font.system(.caption, weight: .heavy).width(.expanded)
    /// Big rounded numerals for days, counts and totals.
    static func numeral(_ style: Font.TextStyle) -> Font { .system(style, design: .rounded, weight: .black) }
}

/// A section label in plain sentence case at a readable size (uppercase, stretched labels read worst).
struct Kicker: View {
    let text: String
    var color: Color = .inkSecondary
    init(_ text: String, color: Color = .inkSecondary) { self.text = text; self.color = color }
    var body: some View {
        Text(text).font(.subheadline.weight(.bold)).foregroundStyle(color)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Warnings and errors always carry an icon and words, never color alone.
struct WarningText: View {
    let text: String
    var body: some View {
        Label {
            Text(text).fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: "exclamationmark.triangle.fill")
        }
        .font(.footnote.weight(.semibold))
        .foregroundStyle(Color.caution)
    }
}

/// A plain progress bar with a marker; used for budget and shopping progress.
struct MeterBar: View {
    let fraction: Double
    var tint: Color = .progress
    var track: Color = .progressTrack
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(track)
                if fraction > 0 {
                    Capsule().fill(tint).frame(width: max(8, geo.size.width * min(fraction, 1)))
                }
            }
        }
        .frame(height: 10)
        .accessibilityHidden(true)
    }
}

/// Large filled action with an icon. Used for Generate and Send.
struct KitchenPrimaryStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.headline, design: .rounded, weight: .bold))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: 56)
            .padding(.horizontal, 16)
            .background(isEnabled ? Color.actionFill : Color.surface, in: Capsule())
            .foregroundStyle(isEnabled ? Color.onAction : Color.inkSecondary)
            .opacity(configuration.isPressed ? 0.8 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

/// Small capsule actions on dinner tiles and in toolbars.
struct ChipStyle: ButtonStyle {
    var filled = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 14)
            .frame(minHeight: 44)
            .background(filled ? Color.actionFill : Color.canvas, in: Capsule())
            .overlay(Capsule().strokeBorder(filled ? Color.clear : Color.hairline, lineWidth: 1))
            .foregroundStyle(filled ? Color.onAction : Color.action)
            .opacity(configuration.isPressed ? 0.7 : 1)
            .contentShape(Capsule())
    }
}

/// Store sections in the order most people walk a Walmart Supercenter: fresh first, frozen last.
enum StoreAisle: Int, CaseIterable, Identifiable {
    case produce, meat, dairy, bread, pantry, frozen
    var id: Int { rawValue }
    var title: String {
        switch self {
        case .produce: return "Produce"
        case .meat: return "Meat"
        case .dairy: return "Dairy and eggs"
        case .bread: return "Tortillas and bread"
        case .pantry: return "Pantry shelves"
        case .frozen: return "Frozen"
        }
    }
    static func of(_ ingredientID: String) -> StoreAisle {
        switch ingredientID {
        case "pepper", "onion", "green-onions", "carrots", "potatoes", "garlic", "sweet-potatoes": return .produce
        case "ground-turkey", "sausage", "chicken-breast", "ground-beef", "bacon": return .meat
        case "cheese", "eggs", "butter", "sour-cream", "mozzarella", "parmesan": return .dairy
        case "tortillas", "hamburger-buns": return .bread
        case "chicken", "corn", "peas-carrots", "frozen-veg", "broccoli", "chicken-thighs", "tilapia", "meatballs",
             "mixed-veg", "green-beans": return .frozen
        default: return .pantry
        }
    }
}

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
    default: return moreDinnerSteps[recipeID] ?? widerPantrySteps[recipeID] ?? []
    }
}

/// Ingredient names for a dinner, shortest useful form: "Chicken, peppers, onions".
func sundayUsesLine(_ recipe: Recipe, limit: Int = 3) -> String {
    let names = Dictionary(uniqueKeysWithValues: SundayPilot.catalog.ingredients.map { ($0.id, $0.name.lowercased()) })
    let used = recipe.ingredients.map(\.ingredientId).filter { $0 != "oil" }.compactMap { names[$0] }
    let shown = used.prefix(limit).joined(separator: ", ")
    return shown.prefix(1).uppercased() + shown.dropFirst()
}

/// Debug-only launch options for repeatable captures, for example `-ppMode shop -ppCookRecipe fajitas`.
enum KitchenLaunch {
    static func value(_ key: String) -> String? {
        #if DEBUG
        return UserDefaults.standard.string(forKey: key)
        #else
        return nil
        #endif
    }
}

/// A concrete picture for each dinner, so it can be recognized at a glance before reading.
/// These are Apple's emoji drawings of the kind of dish, shown on the dinner's own color: a picture
/// of the dish type, never a photo pretending to be this recipe.
enum DinnerPicture {
    static func emoji(_ recipeID: String) -> String {
        switch recipeID {
        case "fajitas": return "🫑"
        case "burrito-bowls": return "🌯"
        case "fried-rice", "cajun-chicken-rice": return "🍚"
        case "quesadillas": return "🫓"
        case "chicken-quesadillas": return "🧀"
        case "turkey-penne", "chicken-penne", "spaghetti-meat-sauce", "sausage-penne", "turkey-spaghetti": return "🍝"
        case "sausage-rice": return "🍛"
        case "chicken-broccoli": return "🥦"
        case "chicken-potatoes": return "🍗"
        case "chicken-fried-rice": return "🥡"
        case "turkey-tacos", "beef-tacos", "egg-bean-tacos": return "🌮"
        case "turkey-chili": return "🌶️"
        case "beef-potato-skillet": return "🥘"
        case "beef-broccoli": return "🍲"
        case "bean-rice-bowls": return "🫘"
        case "loaded-potatoes": return "🥔"
        case "potato-egg-hash": return "🍳"
        case "sausage-potatoes": return "🌭"
        case "bbq-chicken-sweet-potatoes", "sweet-potato-tacos": return "🍠"
        case "teriyaki-chicken": return "🍱"
        case "garlic-butter-tilapia", "fish-tacos": return "🐟"
        case "meatball-spaghetti", "baked-turkey-penne": return "🍝"
        case "bbq-meatball-sliders", "burgers-potatoes": return "🍔"
        case "bbq-beef-sandwiches": return "🥪"
        case "tuna-casserole", "creamy-chicken-rice": return "🥘"
        case "chicken-broccoli-mac", "bacon-mac": return "🧀"
        case "bean-burritos": return "🌯"
        case "bacon-potato-skillet": return "🥓"
        case "chicken-vegetable-soup": return "🍲"
        case "garlic-butter-chicken-penne": return "🧄"
        default: return "🍽️"
        }
    }
}

/// The dinner's picture on its color, with a check once it's cooked.
struct DinnerPictureTile: View {
    let recipeID: String
    var size: CGFloat = 64
    var cooked = false
    @AppStorage(DinnerPhotos.revisionKey) private var photoRevision = 0

    var body: some View {
        let _ = photoRevision
        ZStack(alignment: .bottomTrailing) {
            // A real photo of this recipe when there is one; otherwise the drawing on the dinner's color.
            if let photo = DinnerPhotos.photo(recipeID) {
                Image(uiImage: photo.image).resizable().scaledToFill()
                    .frame(width: size, height: size)
                    .clipShape(RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
            } else {
                RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                    .fill(DinnerTone.color(recipeID))
                    .frame(width: size, height: size)
                    .overlay(Text(DinnerPicture.emoji(recipeID)).font(.system(size: size * 0.52)))
            }
            if cooked {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: size * 0.3, weight: .bold))
                    .foregroundStyle(Color.onAction, Color.actionFill)
                    .background(Circle().fill(Color.actionFill).padding(2))
                    .offset(x: 4, y: 4)
            }
        }
        .accessibilityHidden(true)
    }
}
