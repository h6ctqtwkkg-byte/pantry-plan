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
    @AppStorage(HouseholdDinner.storageKey) private var stored = Data()

    var body: some View {
        let dinners = HouseholdDinner.decode(stored)
        VStack(alignment: .leading, spacing: 8) {
            if !dinners.isEmpty {
                VStack(spacing: 0) {
                    ForEach(dinners) { dinner in
                        NavigationLink {
                            HouseholdDinnerEditor(original: dinner, inThisWeek: currentSlots.contains(dinner.id))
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
    @State private var draft: HouseholdDinner
    @State private var stepsText: String
    @State private var error: String?
    @State private var confirmDelete = false
    @Environment(\.dismiss) private var dismiss

    init(original: HouseholdDinner?, inThisWeek: Bool) {
        self.original = original
        self.inThisWeek = inThisWeek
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
            } header: { Text("Dinner") } footer: {
                Text("Amounts below are for \(draft.servings) \(draft.servings == 1 ? "person" : "people"). Pantry Plan scales them to your household.")
            }
            ForEach(StoreAisle.allCases) { aisle in
                let items = SundayPilot.sampleCatalog.ingredients.filter { StoreAisle.of($0.id) == aisle }
                if !items.isEmpty {
                    Section(aisle.title) {
                        ForEach(items) { ingredient in
                            Picker(selection: amount(for: ingredient.id)) {
                                Text("None").tag(0)
                                ForEach(HouseholdDinner.choices(for: ingredient), id: \.self) { q in
                                    Text(householdAmountLabel(q, ingredient: ingredient)).tag(q)
                                }
                            } label: {
                                Text(ingredient.name)
                            }
                            .pickerStyle(.menu)
                            .frame(minHeight: 44)
                        }
                    }
                }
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
            ToolbarItem(placement: .confirmationAction) { Button("Save", action: save) }
        }
        .confirmationDialog("Delete \(draft.name)?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                HouseholdDinnerStore.save(SundayPilot.householdDinners.filter { $0.id != draft.id })
                dismiss()
            }
        } message: { Text("It won’t be suggested again. This can’t be undone.") }
    }

    private func amount(for ingredientID: String) -> Binding<Int> {
        Binding(get: { draft.items.first { $0.ingredientId == ingredientID }?.quarters ?? 0 },
                set: { q in
                    draft.items.removeAll { $0.ingredientId == ingredientID }
                    if q > 0 { draft.items.append(.init(ingredientId: ingredientID, quarters: q)) }
                })
    }

    private func save() {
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
            HouseholdDinnerStore.save(all)
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
    }
}
