import SwiftUI

/// Pick this week's dinners yourself: every dinner, searchable, in short headed groups, one tap to
/// add or remove. The bar at the bottom shows how many are chosen and what they'd cost (example
/// prices), and one button makes them the week. Headings and filters keep 40-plus dinners scannable.
struct ChooseDinnersSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    let week: SundayWeek
    let apply: ([String]) -> Void

    @State private var chosen: [String]
    @State private var search = ""
    @State private var filter: Filter = .all
    @State private var preview: Recipe?
    private var cooked: Set<String> { (week.cooked ?? []).intersection(week.slots) }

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

    private func matches(_ recipe: Recipe, ingredientNames: [String: String]) -> Bool {
        let words = search.trimmingCharacters(in: .whitespaces).lowercased()
        if !words.isEmpty {
            let haystack = ([recipe.name.lowercased()] + recipe.ingredients.compactMap { ingredientNames[$0.ingredientId] }).joined(separator: " ")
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
        let names = Dictionary(uniqueKeysWithValues: SundayPilot.sampleCatalog.ingredients.map { ($0.id, $0.name.lowercased()) })
        let visible = recipes.filter { matches($0, ingredientNames: names) }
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
                LazyVStack(alignment: .leading, spacing: 16) {
                    if typeSize.isAccessibilitySize {
                        Menu {
                            Picker("Filter dinners", selection: $filter) {
                                ForEach(Filter.allCases) { item in Text(item.rawValue).tag(item) }
                            }
                        } label: {
                            Text("Filter: \(filter.rawValue)")
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .buttonStyle(ChipStyle())
                        DisclosureGroup("Cost estimate") { costNote }
                            .font(.footnote.weight(.semibold))
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(Filter.allCases) { item in
                                    Button(item.rawValue) { filter = item }
                                        .buttonStyle(ChipStyle(filled: filter == item))
                                        .accessibilityAddTraits(filter == item ? .isSelected : [])
                                }
                            }
                        }
                    }
                    let shown = groups
                    if shown.isEmpty {
                        Text("No dinners match. Try other words or another filter.").foregroundStyle(Color.inkSecondary)
                    }
                    ForEach(shown, id: \.title) { group in
                        LazyVStack(alignment: .leading, spacing: 8) {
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
            .navigationTitle(typeSize.isAccessibilitySize ? "Dinners" : "Choose dinners").navigationBarTitleDisplayMode(.inline)
            .sheet(item: $preview) { recipe in
                CatalogDinnerPreview(recipe: recipe, people: week.people,
                                     actionTitle: actionTitle(recipe.id), selectionAction: { toggle(recipe.id) })
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                if typeSize.isAccessibilitySize {
                    ToolbarItem(placement: .principal) {
                        Text("Dinners")
                            .font(.headline)
                            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                            .accessibilityAddTraits(.isHeader)
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button("Clear") { withAnimation(.snappy) { chosen = chosen.filter(cooked.contains) } }
                        .disabled(chosen.allSatisfy(cooked.contains))
                }
            }
        }
        .presentedTint()
    }

    private func row(_ recipe: Recipe) -> some View {
        let isChosen = chosen.contains(recipe.id)
        let photo = DinnerSuggestionPhoto(recipeID: recipe.id)
        let content = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 12))
        return HStack(alignment: typeSize.isAccessibilitySize ? .top : .center, spacing: 8) {
            Button { toggle(recipe.id) } label: {
                content {
                    photo.picture(size: 52)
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
                        if photo.example != nil {
                            Text("Example photo").font(.footnote).foregroundStyle(Color.inkSecondary)
                        }
                        if cooked.contains(recipe.id) {
                            Text("Cooked").font(.footnote).foregroundStyle(Color.inkSecondary)
                        } else if week.skippedRecipes.contains(recipe.id) {
                            Text("You chose never to have this suggested").font(.caption).foregroundStyle(Color.inkSecondary)
                        }
                    }
                    if !typeSize.isAccessibilitySize {
                        Spacer(minLength: 0)
                        Image(systemName: isChosen ? "checkmark.circle.fill" : "plus.circle")
                            .font(.title3).foregroundStyle(actionTitle(recipe.id) == nil ? Color.inkSecondary : Color.action)
                            .accessibilityHidden(true)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(actionTitle(recipe.id) == nil)
            .accessibilityAddTraits(isChosen ? .isSelected : [])
            Button { preview = recipe } label: {
                Image(systemName: "info.circle").font(.title3)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Preview \(recipe.name)")
        }
        .padding(12)
        .background(isChosen ? Color.actionSoft : Color.surface, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(isChosen ? Color.ink : Color.clear, lineWidth: 2))
    }

    private func actionTitle(_ id: String) -> String? {
        if cooked.contains(id) { return nil }
        if chosen.contains(id) { return "Remove from selection" }
        return chosen.count < DinnerLimits.maxDinners ? "Add to selection" : nil
    }

    private var costNote: some View {
        let menu = chosen.isEmpty ? nil : try? SundayPilot.quote(slots: chosen, people: week.people, budgetCents: week.budgetCents, pantry: week.pantry)
        let summary: String = {
            guard let menu else { return "Pick at least one dinner" }
            guard let cents = menu.basket.totals.subtotalCents else { return "Cost incomplete: some prices are missing" }
            let difference = week.budgetCents - cents
            let fit = difference >= 0 ? "\(formatCents(difference)) under" : "\(formatCents(-difference)) over"
            return "About \(formatCents(cents)) · \(fit) your \(formatCents(week.budgetCents)) budget"
        }()
        return Text(summary + (menu == nil ? "" : " (example prices)"))
            .font(.footnote.weight(.semibold)).foregroundStyle(Color.inkSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// Keep the commit action visible without the estimate taking over the list at large sizes.
    private var bottomBar: some View {
        VStack(alignment: .leading, spacing: 6) {
            if !typeSize.isAccessibilitySize { costNote }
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
        guard actionTitle(id) != nil else { return }
        withAnimation(.snappy) {
            if let i = chosen.firstIndex(of: id) { chosen.remove(at: i) }
            else if chosen.count < DinnerLimits.maxDinners { chosen.append(id) }
        }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}

private struct CatalogDinnerPreview: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var credits: DinnerExamplePhoto?
    let recipe: Recipe
    let people: Int
    let actionTitle: String?
    let selectionAction: () -> Void

    var body: some View {
        let photo = DinnerSuggestionPhoto(recipeID: recipe.id)
        let catalog = SundayPilot.catalog
        let details = DinnerDetails.samples[recipe.id]
        let scaled = (try? expandSlots(catalog, [recipe.id], people: people))?.catalog.recipes.first
        let fractional = scaled.map { fractionalCookingAmounts(for: $0, in: catalog) } ?? [:]
        return NavigationStack {
            List {
                Section {
                    Text(recipe.name)
                        .font(.system(.title2, design: .rounded, weight: .bold))
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    photo.picture(size: 120)
                    if let example = photo.example {
                        Button("Example photo", systemImage: "info.circle") { credits = example }
                    }
                    if let details {
                        Text(details.description)
                        Text("About \(details.time(for: people)) min · \(people) \(people == 1 ? "person" : "people")")
                            .foregroundStyle(Color.inkSecondary)
                    }
                }
                Section("Ingredients") {
                    ForEach((scaled ?? recipe).ingredients, id: \.ingredientId) { item in
                        if let ingredient = catalog.ingredients.first(where: { $0.id == item.ingredientId }) {
                            let amount = fractional[item.ingredientId] ?? qtyText(item.qty, ingredient.unit, ingredientID: ingredient.id)
                            if typeSize.isAccessibilitySize {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(ingredient.name)
                                    Text(amount).foregroundStyle(Color.inkSecondary)
                                }
                                .accessibilityElement(children: .combine)
                            } else {
                                LabeledContent(ingredient.name, value: amount)
                            }
                        }
                    }
                }
                let steps = sundayCookingSteps(recipe.id)
                if !steps.isEmpty {
                    Section("Cooking steps") {
                        ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                            Text("\(index + 1). \(step)")
                        }
                    }
                }
            }
            .screenBackground()
            .navigationTitle("Dinner preview")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(item: $credits) { DinnerExamplePhotoCredits(photo: $0) }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } }
                if typeSize.isAccessibilitySize {
                    ToolbarItem(placement: .principal) {
                        Text("Preview")
                            .font(.headline)
                            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                            .accessibilityAddTraits(.isHeader)
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if let actionTitle {
                    Button(actionTitle) { selectionAction(); dismiss() }
                        .buttonStyle(KitchenPrimaryStyle())
                        .padding(12)
                        .background(Color.canvas)
                }
            }
        }
        .presentedTint()
    }
}
