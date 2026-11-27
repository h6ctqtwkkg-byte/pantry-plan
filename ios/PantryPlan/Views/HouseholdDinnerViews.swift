import SwiftUI

/// Saves household dinners and keeps the planner's catalog in step. Writing the stored value
/// also refreshes every view that watches it.
enum HouseholdDinnerStore {
    static func load() {
        SundayPilot.householdDinners = HouseholdDinner.decode(UserDefaults.standard.data(forKey: HouseholdDinner.storageKey) ?? Data())
    }

    static func save(_ dinners: [HouseholdDinner]) {
        SundayPilot.householdDinners = dinners
        UserDefaults.standard.set(HouseholdDinner.encode(dinners), forKey: HouseholdDinner.storageKey)
    }
}

/// The household's own dinners, listed in Who's eating, with a way to add one.
struct YourDinnersSection: View {
    let currentSlots: [String]
    var ingredientsLocked = false
    @AppStorage(HouseholdDinner.storageKey) private var stored = Data()

    var body: some View {
        let dinners = HouseholdDinner.decode(stored)
        VStack(alignment: .leading, spacing: 8) {
            if !dinners.isEmpty {
                VStack(spacing: 0) {
                    ForEach(dinners) { dinner in
                        NavigationLink {
                            HouseholdDinnerEditor(original: dinner, inThisWeek: currentSlots.contains(dinner.id),
                                                  ingredientsLocked: ingredientsLocked && currentSlots.contains(dinner.id))
                        } label: { row(dinner) }
                        .buttonStyle(.plain)
                        if dinner.id != dinners.last?.id { Divider().padding(.leading, 40) }
                    }
                }
                .background(Color.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            if dinners.count < HouseholdDinner.maxCount {
                NavigationLink {
                    HouseholdDinnerEditor(original: nil, inThisWeek: false)
                } label: {
                    Label(dinners.isEmpty ? "Add a dinner your household makes" : "Add another dinner", systemImage: "plus")
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                }
                .font(.body.weight(.semibold))
            }
            Text("Uses groceries from the list and the same example prices. New dinners show up in Swap and in next week’s plan.")
                .font(.footnote).foregroundStyle(Color.inkSecondary)
        }
    }

    private func row(_ dinner: HouseholdDinner) -> some View {
        HStack(spacing: 12) {
            Circle().fill(DinnerTone.color(dinner.id)).frame(width: 16, height: 16).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(dinner.name).font(.body.weight(.semibold)).foregroundStyle(Color.ink)
                if let recipe = dinner.recipe() {
                    Text(sundayUsesLine(recipe)).font(.subheadline).foregroundStyle(Color.inkSecondary)
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.footnote).foregroundStyle(Color.inkSecondary).accessibilityHidden(true)
        }
        .padding(.horizontal, 14).frame(minHeight: 60)
        .contentShape(Rectangle())
    }
}

/// Add or change one household dinner: a name, how many it feeds, groceries by share of a package,
/// and optional steps. Only groceries on the list can be used, so every amount has a package and a price.
struct HouseholdDinnerEditor: View {
    let original: HouseholdDinner?
    let inThisWeek: Bool
    let ingredientsLocked: Bool
    let canAddToWeek: Bool
    let onSave: ((HouseholdDinner, Bool) -> Void)?
    @State private var draft: HouseholdDinner
    @State private var stepsText: String
    @State private var error: String?
    @State private var confirmDelete = false
    @State private var newRecipePhoto: UIImage?
    @State private var removeSavedPhoto = false
    @State private var showRecipePhoto = false
    @State private var showGroceryPicker = false
    @Environment(\.dismiss) private var dismiss

    init(original: HouseholdDinner?, inThisWeek: Bool, ingredientsLocked: Bool = false,
         canAddToWeek: Bool = false, onSave: ((HouseholdDinner, Bool) -> Void)? = nil) {
        self.original = original
        self.inThisWeek = inThisWeek
        self.ingredientsLocked = ingredientsLocked
        self.canAddToWeek = canAddToWeek
        self.onSave = onSave
        let start = original ?? HouseholdDinner(id: HouseholdDinner.newID(), name: "", servings: 4, items: [], steps: [])
        _draft = State(initialValue: start)
        _stepsText = State(initialValue: start.steps.joined(separator: "\n"))
    }

    var body: some View {
        Form {
            Section {
                TextField("Name, for example Mom’s chili", text: $draft.name)
                    .textInputAutocapitalization(.words)
                    .frame(minHeight: 44)
                Stepper(value: $draft.servings, in: 1...8) {
                    Text("Feeds \(draft.servings) \(draft.servings == 1 ? "person" : "people")")
                }
                .frame(minHeight: 44)
                .disabled(ingredientsLocked)
            } header: { Text("Dinner") } footer: {
                Text("Amounts below are for \(draft.servings) \(draft.servings == 1 ? "person" : "people"). Easy Dinners scales them to your household.")
            }
            recipePhotoSection
            if ingredientsLocked {
                Section {
                    Text("This week uses the amounts confirmed at pickup. You can edit the ingredients after this week.")
                        .foregroundStyle(Color.inkSecondary)
                }
            }
            Section {
                ForEach(selectedGroceries) { ingredient in
                    Picker(selection: amount(for: ingredient.id)) {
                        Text("Remove").tag(0)
                        ForEach(HouseholdDinner.choices(for: ingredient), id: \.self) { quarters in
                            Text(householdAmountLabel(quarters, ingredient: ingredient)).tag(quarters)
                        }
                    } label: { Text(ingredient.name) }
                    .pickerStyle(.menu)
                    .frame(minHeight: 44)
                    .disabled(ingredientsLocked)
                }
                if !ingredientsLocked {
                    Button("Add a grocery", systemImage: "plus") { showGroceryPicker = true }
                        .frame(minHeight: 44)
                }
            } header: {
                Text("Groceries")
            } footer: {
                if selectedGroceries.isEmpty { Text("Choose the groceries and amounts for this recipe.") }
            }
            Section {
                TextField("One step per line", text: $stepsText, axis: .vertical)
                    .lineLimit(3...12)
            } header: { Text("Steps (optional)") } footer: {
                Text("Cook mode shows one step at a time. Groceries not on this list can’t be added yet.")
            }
            if let error {
                Section { WarningText(text: error) }
            }
            if canAddToWeek {
                Section {
                    Button("Save and add to this week") { save(addToWeek: true) }
                        .font(.body.weight(.semibold)).frame(minHeight: 44)
                }
            }
            if original != nil {
                Section {
                    Button("Delete this dinner", role: .destructive) { confirmDelete = true }
                        .disabled(inThisWeek)
                        .frame(minHeight: 44)
                } footer: {
                    if inThisWeek { Text("It’s in this week’s dinners. Swap it out first, then delete it.") }
                }
            }
        }
        .screenBackground()
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(original == nil ? "New dinner" : "Your dinner")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) { Button("Save") { save() } }
        }
        .sheet(isPresented: $showGroceryPicker) {
            DinnerGroceryPicker(selected: Set(draft.items.map(\.ingredientId))) { ingredient, quarters in
                amount(for: ingredient.id).wrappedValue = quarters
            }
        }
        .sheet(isPresented: $showRecipePhoto) {
            if let recipePhoto { RecipePhotoSheet(image: recipePhoto) }
        }
        .confirmationDialog("Delete \(draft.name)?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                HouseholdDinnerStore.save(SundayPilot.householdDinners.filter { $0.id != draft.id })
                DinnerPhotos.remove(draft.id)
                DinnerPhotos.remove(draft.id, kind: .recipe)
                dismiss()
            }
        } message: { Text("It won’t be suggested again. This can’t be undone.") }
    }

    private var selectedGroceries: [Ingredient] {
        let ids = Set(draft.items.map(\.ingredientId))
        return SundayPilot.sampleCatalog.ingredients.filter { ids.contains($0.id) }
    }

    private var recipePhoto: UIImage? {
        newRecipePhoto ?? (removeSavedPhoto ? nil : DinnerPhotos.householdPhoto(draft.id, kind: .recipe))
    }

    private var recipePhotoSection: some View {
        Section {
            if recipePhoto != nil {
                Button("View recipe photo", systemImage: "doc.text.image") { showRecipePhoto = true }
                    .frame(minHeight: 44)
            }
            DinnerPhotoPicker(title: recipePhoto == nil ? "Add a recipe photo" : "Change recipe photo",
                              hasPhoto: recipePhoto != nil, onPhoto: { newRecipePhoto = $0; removeSavedPhoto = false },
                              removePhoto: { newRecipePhoto = nil; removeSavedPhoto = true })
        } header: {
            Text("Recipe photo")
        } footer: {
            Text("Photograph a recipe card or cookbook page to read while you cook. The photo stays on this device. Enter groceries below so they count toward the shopping list.")
        }
    }

    private func amount(for ingredientID: String) -> Binding<Int> {
        Binding(get: { draft.items.first { $0.ingredientId == ingredientID }?.quarters ?? 0 },
                set: { q in
                    draft.items.removeAll { $0.ingredientId == ingredientID }
                    if q > 0 { draft.items.append(.init(ingredientId: ingredientID, quarters: q)) }
                })
    }

    private func save(addToWeek: Bool = false) {
        var candidate = draft
        candidate.steps = stepsText.components(separatedBy: .newlines)
        do {
            let clean = try candidate.validated()
            var all = SundayPilot.householdDinners
            if let i = all.firstIndex(where: { $0.id == clean.id }) { all[i] = clean }
            else {
                guard all.count < HouseholdDinner.maxCount else {
                    error = "You can keep up to \(HouseholdDinner.maxCount) of your own dinners."
                    return
                }
                all.append(clean)
            }
            if let newRecipePhoto { try DinnerPhotos.save(newRecipePhoto, for: clean.id, kind: .recipe) }
            else if removeSavedPhoto { DinnerPhotos.remove(clean.id, kind: .recipe) }
            HouseholdDinnerStore.save(all)
            onSave?(clean, addToWeek)
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
    }
}

private struct DinnerGroceryPicker: View {
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""
    @State private var pending: Ingredient?
    @State var selected: Set<String>
    let add: (Ingredient, Int) -> Void

    private var ingredients: [Ingredient] {
        SundayPilot.sampleCatalog.ingredients.filter { ingredient in
            !selected.contains(ingredient.id)
                && (search.isEmpty || ingredient.name.localizedCaseInsensitiveContains(search))
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if ingredients.isEmpty {
                    ContentUnavailableView.search(text: search)
                }
                ForEach(StoreAisle.allCases) { aisle in
                    let options = ingredients.filter { StoreAisle.of($0.id) == aisle }
                    if !options.isEmpty {
                        Section(aisle.title) {
                            ForEach(options) { ingredient in
                                Button(ingredient.name) { pending = ingredient }
                                    .frame(minHeight: 44)
                            }
                        }
                    }
                }
            }
            .searchable(text: $search, prompt: "Find a grocery")
            .screenBackground()
            .navigationTitle("Add a grocery")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .confirmationDialog("How much does the recipe use?", isPresented: Binding(
                get: { pending != nil }, set: { if !$0 { pending = nil } }
            ), titleVisibility: .visible, presenting: pending) { ingredient in
                ForEach(HouseholdDinner.choices(for: ingredient), id: \.self) { quarters in
                    Button(householdAmountLabel(quarters, ingredient: ingredient)) {
                        add(ingredient, quarters)
                        selected.insert(ingredient.id)
                        search = ""
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: { ingredient in Text(ingredient.name) }
        }
        .presentedTint()
    }
}
