import SwiftUI
import UIKit
import UserNotifications

/// Cook mode: read from across the counter. One dinner at a time, ingredients you can tick off,
/// and one large step on its own card with big Back and Next targets. The screen stays awake.
struct CookScreen: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let week: SundayWeek
    let save: (SundayWeek) -> Void
    @Binding var selection: String?
    let openPlan: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var step = Int(KitchenLaunch.value("ppCookStep") ?? "") ?? 0
    @State private var gathered: Set<String> = []
    @State private var showAfterShopping = KitchenLaunch.value("ppSheet") == "after-shopping"
    @State private var showAllSteps = false
    @State private var showRecipePhoto = KitchenLaunch.value("ppSheet") == "recipe-photo"
    @State private var timer: CookTimer?
    @AppStorage(DinnerPhotos.revisionKey) private var photoRevision = 0

    private var recipeID: String? {
        if let selection, week.slots.contains(selection) { return selection }
        #if DEBUG
        // Captures only: open any dinner by id.
        if let selection, SundayPilot.catalog.recipes.contains(where: { $0.id == selection }) { return selection }
        #endif
        return week.slots.first { !(week.cooked?.contains($0) ?? false) } ?? week.slots.first
    }

    var body: some View {
        let _ = photoRevision
        VStack(spacing: 0) {
            if !typeSize.isAccessibilitySize {
                if !week.slots.isEmpty { weekProgress }
                dinnerStrip
            }
            ScrollView {
                if typeSize.isAccessibilitySize && !week.slots.isEmpty {
                    weekProgress
                    dinnerMenu
                }
                if let id = recipeID, let recipe = week.recipe(for: id) {
                    recipeBody(recipe)
                } else {
                    ContentUnavailableView("No dinners yet", systemImage: "frying.pan",
                                           description: Text("Generate dinners in Plan, then cook them here."))
                        .padding(.top, 80)
                }
            }
            .scrollContentBackground(.hidden)
        }
        .background(Color.canvas.ignoresSafeArea())
        .sheet(isPresented: $showAfterShopping) {
            if let target = recipeID {
                AfterShoppingSheet(week: week, target: target, save: save) { selection = $0 }
            }
        }
        .sheet(isPresented: $showRecipePhoto) {
            if let id = recipeID, let photo = DinnerPhotos.householdPhoto(id, kind: .recipe) {
                RecipePhotoSheet(image: photo)
            }
        }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        .onChange(of: recipeID) { _, _ in step = 0; gathered = []; showAllSteps = false }
        .task {
            #if DEBUG
            if KitchenLaunch.value("ppAction") == "timer", let id = recipeID {
                let steps = sundayCookingSteps(id)
                if let minutes = Self.minutes(in: steps[min(step, steps.count - 1)]) {
                    timer = CookTimer(end: Date().addingTimeInterval(TimeInterval(minutes * 60 - 3)), label: "\(SundayPilot.catalog.recipes.first { $0.id == id }?.name ?? id), step \(step + 1)")
                }
            }
            if KitchenLaunch.value("ppAction") == "finish", let id = recipeID {
                step = sundayCookingSteps(id).count - 1
                if !(week.cooked?.contains(id) ?? false) { toggleCooked(id) }
            }
            #endif
        }
    }

    /// Progress through the week's dinners. It counts this week only; there is no streak to lose.
    private var weekProgress: some View {
        let wrap = week.wrap
        return HStack(spacing: 12) {
            Text("\(wrap.cooked) of \(wrap.dinners) cooked")
                .font(.subheadline.weight(.bold)).foregroundStyle(Color.ink)
                .contentTransition(.numericText(value: Double(wrap.cooked)))
                .fixedSize(horizontal: false, vertical: true)
            if !typeSize.isAccessibilitySize {
                MeterBar(fraction: wrap.dinners == 0 ? 0 : Double(wrap.cooked) / Double(wrap.dinners))
                    .frame(maxWidth: 140)
            }
        }
        .animation(reduceMotion ? nil : .snappy(duration: 0.35), value: wrap.cooked)
        .padding(.horizontal, 18).padding(.top, 10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(wrap.cooked) of \(wrap.dinners) dinners cooked this week")
    }

    private var dinnerStrip: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Array(week.slots.enumerated()), id: \.offset) { index, id in
                        let selected = id == recipeID
                        let name = SundayPilot.catalog.recipes.first { $0.id == id }?.name ?? id
                        Button { selection = id } label: {
                            HStack(spacing: 8) {
                                Text("\(index + 1)").font(.numeral(.headline))
                                Text(shortName(name)).font(.subheadline.weight(.semibold)).lineLimit(1)
                                if week.cooked?.contains(id) == true {
                                    Image(systemName: "checkmark").font(.caption.weight(.bold)).accessibilityLabel("Cooked")
                                }
                            }
                            .foregroundStyle(Color.ink)
                            .padding(.horizontal, 14).frame(minHeight: 48)
                            .background(selected ? DinnerTone.color(id) : Color.surface, in: Capsule())
                            .overlay(Capsule().strokeBorder(selected ? Color.ink : Color.clear, lineWidth: 2))
                        }
                        .buttonStyle(.plain)
                        .id(id)
                        .accessibilityLabel("Dinner \(index + 1), \(name)")
                        .accessibilityAddTraits(selected ? [.isSelected, .isButton] : .isButton)
                    }
                }
                .padding(.horizontal, 18).padding(.vertical, 10)
            }
            .onAppear { if let recipeID { proxy.scrollTo(recipeID, anchor: .center) } }
        }
    }

    private var dinnerMenu: some View {
        Menu {
            ForEach(week.slots, id: \.self) { id in
                if let recipe = week.recipe(for: id) {
                    Button {
                        selection = id
                    } label: {
                        if id == recipeID { Label(recipe.name, systemImage: "checkmark") }
                        else { Text(recipe.name) }
                    }
                    .accessibilityValue(week.cooked?.contains(id) == true ? "Cooked" : "")
                }
            }
        } label: {
            Label("Choose dinner", systemImage: "chevron.down")
                .fixedSize(horizontal: false, vertical: true)
        }
        .buttonStyle(ChipStyle())
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
    }

    private var makeAnotherDinner: some View {
        Button { showAfterShopping = true } label: {
            Label("Make another dinner", systemImage: "arrow.triangle.2.circlepath")
                .fixedSize(horizontal: false, vertical: true)
        }
        .buttonStyle(ChipStyle())
    }

    @ViewBuilder private func recipeBody(_ recipe: Recipe) -> some View {
        let steps = sundayCookingSteps(recipe.id)
        let current = min(step, max(steps.count - 1, 0))
        let missing = (try? week.missingForDinner(recipe.id)) ?? []
        let cooked = week.cooked?.contains(recipe.id) == true
        let canReplace = !cooked && week.slots.contains(recipe.id)
        VStack(alignment: .leading, spacing: 20) {
            if let photo = DinnerPhotos.photo(recipe.id) {
                // A real photo of this recipe, labeled with whose it is.
                VStack(alignment: .leading, spacing: 4) {
                    Image(uiImage: photo.image).resizable().scaledToFill()
                        .frame(maxWidth: .infinity).frame(height: typeSize.isAccessibilitySize ? 160 : 200)
                        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                        .accessibilityLabel("Photo of \(recipe.name)")
                    Text(photo.isHousehold ? "Your photo" : "Our photo of this recipe, cooked as written")
                        .font(.caption).foregroundStyle(Color.inkSecondary)
                }
            }
            VStack(alignment: .leading, spacing: 6) {
                Kicker("Serves \(week.people)")
                Text(recipe.name).font(.system(typeSize.isAccessibilitySize ? .title2 : .largeTitle, design: .rounded, weight: .black))
                    .foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
            }
            if DinnerPhotos.householdPhoto(recipe.id, kind: .recipe) != nil {
                Button("View recipe photo", systemImage: "doc.text.image") { showRecipePhoto = true }
                    .buttonStyle(ChipStyle())
            }
            if !missing.isEmpty {
                WarningText(text: "Still needed for this dinner: " + missing.map { $0.name.lowercased() }.formatted(.list(type: .and)) + ".")
            }
            if canReplace && (!typeSize.isAccessibilitySize || !missing.isEmpty) { makeAnotherDinner }
            if !steps.isEmpty {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Kicker("Step \(current + 1) of \(steps.count)", color: .cookSecondary)
                        Spacer()
                        if !typeSize.isAccessibilitySize {
                            HStack(spacing: 6) {
                                ForEach(steps.indices, id: \.self) { i in
                                    Capsule().fill(i <= current ? Color.actionFill : Color.cookSecondary.opacity(0.35))
                                        .frame(width: i == current ? 22 : 10, height: 8)
                                }
                            }
                            .accessibilityHidden(true)
                        }
                    }
                    Text(steps[current])
                        .font(.system(.title2, design: .rounded, weight: .semibold))
                        .foregroundStyle(Color.cookInk)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, minHeight: 120, alignment: .topLeading)
                        .accessibilityLabel("Step \(current + 1) of \(steps.count). \(steps[current])")
                    // The amounts this step needs, right under it, so nobody scrolls back mid-step.
                    let uses = stepUses(steps[current], recipe: recipe)
                    if !uses.isEmpty {
                        Text("Uses: " + uses.joined(separator: " · "))
                            .font(.subheadline.weight(.semibold)).foregroundStyle(Color.cookSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    timerControl(step: steps[current], number: current + 1, recipe: recipe)
                    let buttons = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))
                    buttons {
                        Button { withAnimation(.snappy) { step = max(current - 1, 0) } } label: {
                            Label("Back", systemImage: "chevron.left").frame(maxWidth: .infinity, minHeight: 60)
                        }
                        .buttonStyle(NightButtonStyle(filled: false))
                        .disabled(current == 0)
                        if current < steps.count - 1 {
                            Button { withAnimation(.snappy) { step = current + 1 } } label: {
                                Label("Next step", systemImage: "chevron.right").frame(maxWidth: .infinity, minHeight: 60)
                            }
                            .buttonStyle(NightButtonStyle(filled: true))
                        } else {
                            Button { toggleCooked(recipe.id) } label: {
                                Label(cooked ? "Cooked" : "Done · mark cooked", systemImage: cooked ? "checkmark.seal.fill" : "checkmark")
                                    .frame(maxWidth: .infinity, minHeight: 60)
                            }
                            .buttonStyle(NightButtonStyle(filled: !cooked))
                        }
                    }
                }
                .padding(18)
                .background(Color.cookCard, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                if canReplace && typeSize.isAccessibilitySize && missing.isEmpty { makeAnotherDinner }
                DisclosureGroup("All steps", isExpanded: $showAllSteps) {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(Array(steps.enumerated()), id: \.offset) { index, text in
                            Button { step = index } label: {
                                HStack(alignment: .firstTextBaseline, spacing: 12) {
                                    Text("\(index + 1)").font(.numeral(.title3)).foregroundStyle(Color.action)
                                    Text(text).foregroundStyle(Color.ink).multilineTextAlignment(.leading)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.top, 8)
                }
                .font(.body.weight(.semibold))
            }
            ingredients(recipe)
            if cooked {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) { afterCooking(recipe) }
                    VStack(alignment: .leading, spacing: 8) { afterCooking(recipe) }
                }
                if week.wrap.allCooked { weekDone }
            }
        }
        .padding(.horizontal, 18).padding(.bottom, 28)
    }

    @ViewBuilder private func ingredients(_ recipe: Recipe) -> some View {
        let catalog = SundayPilot.catalog
        if let expanded = try? expandSlots(catalog, [recipe.id], people: week.people).catalog.recipes.first {
            let fractions = fractionalCookingAmounts(for: expanded, in: catalog)
            let columns = typeSize.isAccessibilitySize ? [GridItem(.flexible())] : [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]
            VStack(alignment: .leading, spacing: 10) {
                Kicker("Ingredients · \(gathered.count) of \(expanded.ingredients.count) ready")
                LazyVGrid(columns: columns, alignment: .leading, spacing: 10) {
                    ForEach(expanded.ingredients, id: \.ingredientId) { item in
                        if let ingredient = catalog.ingredients.first(where: { $0.id == item.ingredientId }) {
                            let done = gathered.contains(item.ingredientId)
                            let amount = fractions[ingredient.id] ?? cookAmount(item.qty, ingredient)
                            Button {
                                if done { gathered.remove(item.ingredientId) } else { gathered.insert(item.ingredientId) }
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(amount).font(.system(.headline, design: .rounded, weight: .heavy))
                                        .foregroundStyle(done ? Color.inkSecondary : Color.ink)
                                    Text(ingredient.name).font(.subheadline)
                                        .foregroundStyle(Color.inkSecondary).strikethrough(done)
                                }
                                .padding(12)
                                .frame(maxWidth: .infinity, minHeight: 64, alignment: .topLeading)
                                .background(done ? Color.canvas : DinnerTone.color(recipe.id).opacity(0.55),
                                            in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .strokeBorder(done ? Color.hairline : Color.clear, lineWidth: 1))
                                .contentShape(RoundedRectangle(cornerRadius: 16))
                            }
                            .buttonStyle(.plain)
                            .accessibilityElement(children: .combine)
                            .accessibilityValue(done ? "Gathered" : "Not gathered")
                        }
                    }
                }
            }
        }
    }

    /// The last dinner of the week ends on a clear, good note, then points to next week.
    private var weekDone: some View {
        let wrap = week.wrap
        return VStack(alignment: .leading, spacing: 10) {
            Label("That’s every dinner this week", systemImage: "checkmark.seal.fill")
                .font(.system(.title3, design: .rounded, weight: .heavy)).foregroundStyle(Color.cookInk)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(wrap.favorites > 0
                 ? "\(wrap.dinners) dinners cooked, \(wrap.favorites) of them \(wrap.favorites == 1 ? "a favorite" : "favorites"). Next week is ready when you are."
                 : "\(wrap.dinners) dinners cooked. Next week is ready when you are.")
                .font(.body).foregroundStyle(Color.cookSecondary).fixedSize(horizontal: false, vertical: true)
            Button(action: openPlan) {
                Label("See next week", systemImage: "calendar").frame(maxWidth: .infinity, minHeight: 56)
            }
            .buttonStyle(NightButtonStyle(filled: true))
        }
        .padding(18)
        .background(Color.cookCard, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    /// A step that names a time gets a one-tap timer. It keeps counting if you leave Cook, and an
    /// alert says when it's done (if notifications are allowed).
    @ViewBuilder private func timerControl(step: String, number: Int, recipe: Recipe) -> some View {
        if let timer {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let left = max(0, Int(timer.end.timeIntervalSince(context.date).rounded(.up)))
                HStack(spacing: 10) {
                    Label(left == 0 ? "Time’s up · \(timer.label)" : "\(left / 60):\(String(format: "%02d", left % 60)) left · \(timer.label)",
                          systemImage: left == 0 ? "bell.fill" : "timer")
                        .font(.system(.headline, design: .rounded, weight: .bold)).monospacedDigit()
                        .foregroundStyle(Color.cookInk)
                    Spacer(minLength: 4)
                    Button(left == 0 ? "Done" : "Stop") { stopTimer() }
                        .font(.body.weight(.semibold)).frame(minWidth: 44, minHeight: 44)
                }
                .accessibilityElement(children: .combine)
            }
            .task(id: timer.end) {
                let wait = timer.end.timeIntervalSinceNow
                if wait > 0 { try? await Task.sleep(for: .seconds(wait)) }
                if !Task.isCancelled { UINotificationFeedbackGenerator().notificationOccurred(.success) }
            }
        } else if let minutes = Self.minutes(in: step) {
            Button { startTimer(minutes: minutes, label: "\(recipe.name), step \(number)") } label: {
                Label("Start \(minutes)-minute timer", systemImage: "timer")
            }
            .buttonStyle(ChipStyle())
        }
    }

    /// The first time a step names: "20 minutes", "12 to 15 minutes", "about 30 minutes".
    static func minutes(in step: String) -> Int? {
        guard let regex = try? NSRegularExpression(pattern: #"(\d{1,3})(?:\s*(?:to|-|–)\s*(\d{1,3}))?\s*minutes?"#, options: .caseInsensitive),
              let match = regex.firstMatch(in: step, range: NSRange(step.startIndex..., in: step)) else { return nil }
        // For a range, time the longer end; check early if you like.
        let pick = match.range(at: 2).location != NSNotFound ? 2 : 1
        guard let range = Range(match.range(at: pick), in: step), let value = Int(step[range]), (1...240).contains(value) else { return nil }
        return value
    }

    private func startTimer(minutes: Int, label: String) {
        let end = Date().addingTimeInterval(TimeInterval(minutes * 60))
        timer = CookTimer(end: end, label: label)
        Task {
            let center = UNUserNotificationCenter.current()
            let settings = await center.notificationSettings()
            if settings.authorizationStatus == .notDetermined {
                _ = try? await center.requestAuthorization(options: [.alert, .sound])
            }
            let content = UNMutableNotificationContent()
            content.title = "Time’s up"
            content.body = label
            content.sound = .default
            let request = UNNotificationRequest(identifier: CookTimer.notificationID, content: content,
                                                trigger: UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(minutes * 60), repeats: false))
            try? await center.add(request)
        }
    }

    private func stopTimer() {
        timer = nil
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [CookTimer.notificationID])
    }

    /// Amounts for this household, keyed by grocery, in the same words as the ingredient list.
    private func cookingAmounts(_ recipe: Recipe) -> [(id: String, text: String)] {
        let catalog = SundayPilot.catalog
        guard let expanded = try? expandSlots(catalog, [recipe.id], people: week.people).catalog.recipes.first else { return [] }
        let fractions = fractionalCookingAmounts(for: expanded, in: catalog)
        return expanded.ingredients.compactMap { item in
            guard let ingredient = catalog.ingredients.first(where: { $0.id == item.ingredientId }) else { return nil }
            let amount = fractions[ingredient.id] ?? cookAmount(item.qty, ingredient)
            return (ingredient.id, "\(amount) \(ingredient.name.lowercased())")
        }
    }

    /// Groceries a step mentions, matched by plain words in the step text.
    private func stepUses(_ step: String, recipe: Recipe) -> [String] {
        let text = " " + step.lowercased()
        let withoutGreenOnions = text.replacingOccurrences(of: "green onion", with: "")
        let words: [String: [String]] = [
            "chicken": ["chicken"], "pepper": ["pepper"], "onion": ["onion"], "green-onions": ["green onion"],
            "tortillas": ["tortilla"], "taco-seasoning": ["taco seasoning"], "salsa": ["salsa"], "cheese": ["cheese"],
            "black-beans": ["bean"], "kidney-beans": ["bean"], "corn": ["corn"], "eggs": ["egg"],
            "peas-carrots": ["vegetables", "peas"], "soy-sauce": ["soy"], "ground-turkey": ["turkey"], "penne": ["penne"],
            "marinara": ["marinara"], "sausage": ["sausage"], "cajun-seasoning": ["cajun"], "rice": [" rice"],
            "oil": [" oil"], "ground-beef": ["beef"], "potatoes": ["potato"], "spaghetti": ["spaghetti"],
            "diced-tomatoes": ["tomato"], "broccoli": ["broccoli"],
            "bacon": ["bacon"], "chicken-thighs": ["chicken"], "tilapia": ["tilapia", "fish"], "meatballs": ["meatball"],
            "tuna": ["tuna"], "garlic": ["garlic"], "butter": ["butter"], "sour-cream": ["sour cream"],
            "mozzarella": ["mozzarella"], "parmesan": ["parmesan"], "chicken-broth": ["broth"], "elbows": ["macaroni"],
            "bbq-sauce": ["bbq"], "teriyaki": ["teriyaki"], "refried-beans": ["bean"], "cream-of-chicken": ["soup"],
            "hamburger-buns": ["bun"], "sweet-potatoes": ["sweet potato"], "mixed-veg": ["vegetables"], "green-beans": ["green bean"],
        ]
        return cookingAmounts(recipe).compactMap { item in
            let haystack = item.id == "onion" ? withoutGreenOnions : text
            return (words[item.id] ?? [item.id]).contains(where: haystack.contains) ? item.text : nil
        }
    }

    /// After cooking: keep it as a favorite (favorites come first in future weeks), or undo the mark.
    @ViewBuilder private func afterCooking(_ recipe: Recipe) -> some View {
        let favorite = week.favorites.contains(recipe.id)
        Button {
            var updated = week
            if favorite { updated.favorites.remove(recipe.id) } else { updated.favorites.insert(recipe.id) }
            save(updated)
        } label: {
            Label(favorite ? "Favorite" : "Make it a favorite", systemImage: favorite ? "heart.fill" : "heart")
        }
        .buttonStyle(ChipStyle(filled: favorite))
        // The opposite of a favorite: never suggested again (it can be undone in Who's eating, under Never suggest).
        let never = week.excluded.contains(recipe.id)
        Button {
            var updated = week
            if never { updated.excluded.remove(recipe.id) } else { updated.excluded.insert(recipe.id); updated.favorites.remove(recipe.id) }
            save(updated)
        } label: {
            Label(never ? "Won’t be suggested · Undo" : "Not again", systemImage: never ? "arrow.uturn.backward" : "hand.thumbsdown")
        }
        .buttonStyle(ChipStyle())
        .accessibilityHint(never ? "Lets this dinner be suggested again" : "Stops suggesting this dinner in future weeks")
        DinnerPhotoButton(recipeID: recipe.id, recipeName: recipe.name)
        Button("Mark as not cooked") { toggleCooked(recipe.id) }.frame(minHeight: 44)
    }

    private func toggleCooked(_ id: String) {
        var updated = week
        var cooked = updated.cooked ?? []
        if cooked.contains(id) { cooked.remove(id) } else { cooked.insert(id) }
        updated.cooked = cooked
        save(updated)
    }

    private func shortName(_ name: String) -> String {
        let words = name.split(separator: " ")
        return words.count > 3 ? words.suffix(2).joined(separator: " ").capitalized : name
    }
}

/// Buttons on the cooking step card.
private struct NightButtonStyle: ButtonStyle {
    let filled: Bool
    @Environment(\.isEnabled) private var isEnabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.headline, design: .rounded, weight: .bold))
            .foregroundStyle(filled ? Color.onAction : Color.cookInk)
            .background(filled ? Color.actionFill : Color.cookQuiet, in: Capsule())
            .opacity(isEnabled ? (configuration.isPressed ? 0.75 : 1) : 0.35)
    }
}


/// One running cooking timer.
private struct CookTimer: Equatable {
    static let notificationID = "pantryplan.cook-timer"
    let end: Date
    let label: String
}


/// "12 oz", "1 can", "4" (eggs, tortillas): kitchen words for one cooking amount.
func cookAmount(_ qty: Int, _ ingredient: Ingredient) -> String {
    guard ingredient.unit == .count else { return qtyText(qty, ingredient.unit, ingredientID: ingredient.id) }
    let label = quantityUnitLabel(ingredient.unit, ingredientID: ingredient.id, count: qty)
    return label == ingredient.unit.label ? "\(qty)" : "\(qty) \(label)"
}
