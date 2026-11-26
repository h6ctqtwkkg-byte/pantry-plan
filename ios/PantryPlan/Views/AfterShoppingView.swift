import SwiftUI

struct AfterShoppingSheet: View {
    let week: SundayWeek
    let target: String
    let save: (SundayWeek) -> Void
    let applied: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var counts: [String: Int] = [:]
    @State private var substituteAmounts: [String: Int] = [:]
    @State private var confirmedWeek: SundayWeek?
    @State private var options: [AfterShoppingOption]?
    @State private var reviewPackages = false
    @State private var pairToConfirm: AfterShoppingOption?
    @State private var error: String?

    private var activeWeek: SundayWeek { confirmedWeek ?? week }

    var body: some View {
        NavigationStack {
            List {
                if let options {
                    if let missing = try? activeWeek.missingForDinner(target), !missing.isEmpty {
                        Section("Missing for \(dinnerName)") {
                            ForEach(missing) { line in
                                LabeledContent(line.name, value: qtyText(line.toBuy, line.unit, ingredientID: line.id))
                            }
                        }
                    }
                    matchingSection(options.filter { $0.otherChange == nil }, title: "Cook with what you have")
                    matchingSection(options.filter { $0.otherChange != nil }, title: "Change two dinners")
                    if options.isEmpty {
                        Section {
                            Text("No other dinner fits the groceries you confirmed. You can review the counts or see what you’d need to buy.")
                                .foregroundStyle(Color.inkSecondary)
                        } header: { Text("Instead of " + dinnerName) }
                    }
                    if let free = try? activeWeek.stockForDinner(target), !free.isEmpty {
                        Section {
                            DisclosureGroup("Groceries available for this dinner") {
                                ForEach(SundayPilot.sampleCatalog.ingredients.filter { free[$0.id] != nil }) { ingredient in
                                    if let amount = free[ingredient.id] {
                                        LabeledContent(ingredient.name, value: cookAmount(amount, ingredient))
                                    }
                                }
                            }
                            .frame(minHeight: 44)
                        } footer: {
                            Text("Includes confirmed groceries after holding enough for your other dinners.")
                        }
                    }
                    if options.isEmpty, let suggestions = try? activeWeek.afterShoppingShortfalls(replacing: target), !suggestions.isEmpty {
                        Section {
                            ForEach(suggestions.prefix(3)) { suggestion in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(suggestion.recipe.name).font(.headline)
                                    Text(suggestion.groceries.map { "\($0.packages) × \($0.packageLabel) of \($0.name.lowercased())" }
                                        .formatted(.list(type: .and)))
                                        .font(.subheadline).foregroundStyle(Color.inkSecondary)
                                }.padding(.vertical, 4)
                            }
                        } header: { Text("If you buy more") } footer: { Text("These packages cover the replacement and the rest of your week.") }
                    }
                    Button("Review groceries received") { reviewPackages = true; self.options = nil }
                        .frame(minHeight: 44)
                } else if let menu = try? activeWeek.groceryMenu() {
                    Section {
                        if !menu.basket.purchaseLines.isEmpty {
                            let expected = menu.basket.purchaseLines.reduce(0) { $0 + $1.packages }
                            let received = counts.values.reduce(0, +)
                            LabeledContent("Matching packs received", value: "\(received) of \(expected)")
                            DisclosureGroup("Something missing?", isExpanded: $reviewPackages) {
                                ForEach(menu.basket.purchaseLines) { line in
                                    Stepper(value: Binding(get: { counts[line.id, default: 0] }, set: { counts[line.id] = $0 }),
                                            in: 0...line.packages) {
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(line.name).font(.headline)
                                            Text("\(counts[line.id, default: 0]) × \(line.packageLabel)").font(.subheadline)
                                        }
                                    }
                                }
                            }
                            DisclosureGroup("Same grocery, different package size") {
                                let entries = menu.basket.purchaseLines.filter { counts[$0.id, default: 0] < $0.packages || substituteAmounts[$0.id, default: 0] > 0 }
                                if entries.isEmpty {
                                    Text("Reduce the matching pack count for that grocery above.")
                                        .foregroundStyle(Color.inkSecondary)
                                }
                                ForEach(entries) { line in substitutePicker(line) }
                            }
                        } else {
                            Text("Your recorded food at home covers the shopping list.")
                        }
                    } header: { Text("What came home?") } footer: {
                        Text("Count packs that match the list. Record the same grocery in a different size separately, using the amount on its label. The app holds groceries for other dinners, including portions already cooked.")
                    }
                    Button("Confirm and find dinners") {
                        do {
                            var updated = activeWeek
                            try updated.confirmPickup(counts, substituteAmounts: substituteAmounts.filter { $0.value > 0 })
                            let matches = try updated.afterShoppingOptions(replacing: target)
                            save(updated)
                            confirmedWeek = updated
                            options = matches
                        } catch { self.error = error.localizedDescription }
                    }.font(.headline).frame(minHeight: 44)
                } else {
                    Text("Open this week’s grocery list before looking for a replacement.")
                }
            }
            .navigationTitle(options == nil ? "Confirm groceries" : "Make something else")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
            .onAppear {
                if let pickup = week.pickup {
                    counts = pickup.received
                    substituteAmounts = pickup.substituteAmounts ?? [:]
                    do { options = try week.afterShoppingOptions(replacing: target) }
                    catch { self.error = error.localizedDescription }
                } else if let menu = try? week.groceryMenu() {
                    counts = Dictionary(uniqueKeysWithValues: menu.basket.purchaseLines.map { ($0.id, $0.packages) })
                }
            }
            .confirmationDialog("Change both dinners?", isPresented: Binding(get: { pairToConfirm != nil }, set: { if !$0 { pairToConfirm = nil } }), presenting: pairToConfirm) { option in
                Button("Use both changes") { apply(option) }
                Button("Keep my dinners", role: .cancel) {}
            } message: { option in Text(option.otherChange ?? "") }
            .alert("Couldn’t update dinners", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("OK") { error = nil }
            } message: { Text(error ?? "") }
        }
        .presentedTint()
    }

    private func substitutePicker(_ line: BasketLine) -> some View {
        let selection = Binding(get: { substituteAmounts[line.id, default: 0] }, set: { substituteAmounts[line.id] = $0 })
        let portions = [0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 12, 16, 24, 32]
        let amounts = Set(portions.map { line.packageQty * $0 / 4 } + [selection.wrappedValue]).sorted()
        return Picker(line.name, selection: selection) {
            ForEach(amounts, id: \.self) { amount in
                Text(amount == 0 ? "None" : qtyText(amount, line.unit, ingredientID: line.id)).tag(amount)
            }
        }
        .pickerStyle(.menu)
        .frame(minHeight: 44)
    }

    @ViewBuilder private func matchingSection(_ matches: [AfterShoppingOption], title: String) -> some View {
        if !matches.isEmpty {
            Section {
                ForEach(matches) { option in
                    Button {
                        if option.otherChange != nil { pairToConfirm = option } else { apply(option) }
                    } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(option.dinner.name).font(.headline)
                            Text(option.otherChange ?? (week.slots.count == 1 ? "You have the groceries for this." : "Your other dinners are still covered."))
                                .font(.subheadline).foregroundStyle(Color.inkSecondary)
                            if !option.usesFromStock.isEmpty {
                                Text("Uses " + option.usesFromStock.prefix(3).formatted(.list(type: .and)))
                                    .font(.footnote).foregroundStyle(Color.inkSecondary)
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).padding(.vertical, 4)
                    }
                    .accessibilityHint(option.otherChange == nil ? "Swaps this dinner" : "Reviews both changes")
                }
            } header: { Text(title) }
        }
    }

    private func apply(_ option: AfterShoppingOption) {
        do {
            var updated = activeWeek
            try updated.applyAfterShopping(option, replacing: target)
            save(updated)
            applied(option.dinner.id)
            dismiss()
        } catch { self.error = error.localizedDescription }
    }

    private var dinnerName: String {
        activeWeek.recipe(for: target)?.name ?? target
    }
}
