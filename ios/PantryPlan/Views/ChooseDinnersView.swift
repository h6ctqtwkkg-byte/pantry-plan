import SwiftUI

/// Pick this week's dinners yourself: every dinner, searchable, in short headed groups, one tap to
/// add or remove. The bar at the bottom shows how many are chosen and what they'd cost (example
/// prices), and one button makes them the week. Headings and filters keep 40-plus dinners scannable.
struct ChooseDinnersSheet: View {
    @Environment(\.dismiss) private var dismiss
    let week: SundayWeek
    let apply: ([String]) -> Void

    @State private var chosen: [String]
    @State private var search = ""
    @State private var filter: Filter = .all

    init(week: SundayWeek, apply: @escaping ([String]) -> Void) {
        self.week = week
        self.apply = apply
        _chosen = State(initialValue: week.slots)
    }

    enum Filter: String, CaseIterable, Identifiable {
        case all = "All", favorites = "Favorites", mine = "Your dinners", chicken = "Chicken", beef = "Beef",
             turkey = "Turkey", fish = "Fish", pork = "Sausage and bacon", meatless = "No meat"
        var id: Self { self }
    }

    private var recipes: [Recipe] { SundayPilot.catalog.recipes }

    private func matches(_ recipe: Recipe) -> Bool {
        let words = search.trimmingCharacters(in: .whitespaces).lowercased()
        if !words.isEmpty {
            let names = Dictionary(uniqueKeysWithValues: SundayPilot.catalog.ingredients.map { ($0.id, $0.name.lowercased()) })
            let haystack = ([recipe.name.lowercased()] + recipe.ingredients.compactMap { names[$0.ingredientId] }).joined(separator: " ")
            guard words.split(separator: " ").allSatisfy({ haystack.contains($0) }) else { return false }
        }
        let protein = SundayPilot.traits(recipe).protein
        switch filter {
        case .all: return true
        case .favorites: return week.favorites.contains(recipe.id)
        case .mine: return HouseholdDinner.isHousehold(recipe.id)
        case .chicken: return protein == "chicken"
        case .beef: return protein == "ground-beef" || protein == "meatballs"
        case .turkey: return protein == "ground-turkey"
        case .fish: return protein == "fish"
        case .pork: return protein == "sausage" || protein == "bacon"
        case .meatless: return ["beans", "eggs", "other"].contains(protein)
        }
    }

    /// Chosen first (in the order picked), then favorites, then by main ingredient.
    private var groups: [(title: String, recipes: [Recipe])] {
        let visible = recipes.filter(matches)
        var result: [(String, [Recipe])] = []
        let picked = chosen.compactMap { id in visible.first { $0.id == id } }
        if !picked.isEmpty { result.append(("Chosen", picked)) }
        let rest = visible.filter { !chosen.contains($0.id) }
        let favorites = rest.filter { week.favorites.contains($0.id) }
        if !favorites.isEmpty { result.append(("Your favorites", favorites)) }
        let mine = rest.filter { HouseholdDinner.isHousehold($0.id) && !week.favorites.contains($0.id) }
        if !mine.isEmpty { result.append(("Your dinners", mine)) }
        let others = rest.filter { !week.favorites.contains($0.id) && !HouseholdDinner.isHousehold($0.id) }
        let families: [(String, String)] = [("chicken", "Chicken"), ("ground-beef", "Beef"), ("meatballs", "Meatballs"),
                                            ("ground-turkey", "Turkey"), ("fish", "Fish"), ("sausage", "Smoked sausage"),
                                            ("bacon", "Bacon"), ("beans", "Beans"), ("eggs", "Eggs"), ("other", "More dinners")]
        for (key, title) in families {
            let group = others.filter { SundayPilot.traits($0).protein == key }
            if !group.isEmpty { result.append((title, group)) }
        }
        return result
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Tap the dinners you want this week, up to \(DinnerLimits.maxDinners).")
                        .font(.body).foregroundStyle(Color.ink)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(Filter.allCases) { item in
                                Button(item.rawValue) { filter = item }
                                    .buttonStyle(ChipStyle(filled: filter == item))
                                    .accessibilityAddTraits(filter == item ? .isSelected : [])
                            }
                        }
                    }
                    let shown = groups
                    if shown.isEmpty {
                        Text("No dinners match. Try other words or another filter.").foregroundStyle(Color.inkSecondary)
                    }
                    ForEach(shown, id: \.title) { group in
                        VStack(alignment: .leading, spacing: 8) {
                            Kicker(group.title + (group.title == "Chosen" ? " · \(chosen.count)" : ""), color: .ink)
                            ForEach(group.recipes) { recipe in row(recipe) }
                        }
                    }
                }
                .padding(.horizontal, 18).padding(.top, 8).padding(.bottom, 120)
            }
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search dinners or groceries")
            .scrollDismissesKeyboard(.interactively)
            .scrollContentBackground(.hidden)
            .background(Color.canvas.ignoresSafeArea())
            .safeAreaInset(edge: .bottom, spacing: 0) { bottomBar }
            .navigationTitle("Choose dinners").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .primaryAction) {
                    Button("Clear") { withAnimation(.snappy) { chosen = [] } }.disabled(chosen.isEmpty)
                }
            }
        }
        .presentedTint()
    }

    private func row(_ recipe: Recipe) -> some View {
        let isChosen = chosen.contains(recipe.id)
        let full = chosen.count >= DinnerLimits.maxDinners
        return Button { toggle(recipe.id) } label: {
            HStack(spacing: 12) {
                DinnerPictureTile(recipeID: recipe.id, size: 52)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 5) {
                        Text(recipe.name).font(.system(.headline, design: .rounded, weight: .bold)).foregroundStyle(Color.ink)
                            .fixedSize(horizontal: false, vertical: true)
                        if week.favorites.contains(recipe.id) {
                            Image(systemName: "heart.fill").font(.footnote).foregroundStyle(Color.action).accessibilityLabel("Favorite")
                        }
                    }
                    Text(sundayUsesLine(recipe)).font(.subheadline).foregroundStyle(Color.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    if week.skippedRecipes.contains(recipe.id) {
                        Text("You chose never to have this suggested").font(.caption).foregroundStyle(Color.inkSecondary)
                    }
                }
                Spacer(minLength: 8)
                Image(systemName: isChosen ? "checkmark.circle.fill" : "plus.circle")
                    .font(.title).foregroundStyle(isChosen ? Color.action : (full ? Color.hairline : Color.inputEdge))
                    .accessibilityHidden(true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isChosen ? Color.actionSoft : Color.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(isChosen ? Color.ink : Color.clear, lineWidth: 2))
            .contentShape(RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain)
        .disabled(!isChosen && full)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
        .accessibilityHint(isChosen ? "Removes it from this week" : (full ? "This week already has seven dinners" : "Adds it to this week"))
    }

    /// The count, the cost of exactly these dinners at example prices, and the one button.
    private var bottomBar: some View {
        let menu = chosen.isEmpty ? nil : try? SundayPilot.quote(slots: chosen, people: week.people, budgetCents: week.budgetCents, pantry: week.pantry)
        let summary: String = {
            guard let menu else { return "Pick at least one dinner" }
            guard let cents = menu.basket.totals.subtotalCents else { return "Cost incomplete: some prices are missing" }
            let difference = week.budgetCents - cents
            let fit = difference >= 0 ? "\(formatCents(difference)) under" : "\(formatCents(-difference)) over"
            return "About \(formatCents(cents)) · \(fit) your \(formatCents(week.budgetCents)) budget"
        }()
        return VStack(alignment: .leading, spacing: 6) {
            Text(summary + (menu == nil ? "" : " (example prices)"))
                .font(.footnote.weight(.semibold)).foregroundStyle(Color.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                apply(chosen)
                dismiss()
            } label: {
                Label(chosen.isEmpty ? "Choose your dinners" : "Use these \(chosen.count) \(chosen.count == 1 ? "dinner" : "dinners")",
                      systemImage: "checkmark")
            }
            .buttonStyle(KitchenPrimaryStyle())
            .disabled(chosen.isEmpty)
        }
        .padding(.horizontal, 18).padding(.vertical, 10)
        .background(Color.canvas.opacity(0.97).ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) { Divider() }
    }

    private func toggle(_ id: String) {
        withAnimation(.snappy) {
            if let i = chosen.firstIndex(of: id) { chosen.remove(at: i) }
            else if chosen.count < DinnerLimits.maxDinners { chosen.append(id) }
        }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}
