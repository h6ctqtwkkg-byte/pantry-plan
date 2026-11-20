import SwiftUI

struct ExtraGroceriesView: View {
    @Environment(AppModel.self) private var model
    let groceries: [ExtraGrocery]
    let hidePickedUp: Bool

    var body: some View {
        let totals = ExtraGroceryTotals(groceries)
        let visible = hidePickedUp ? groceries.filter { !model.isChecked($0.checkKey) } : groceries

        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                ShelfLabel("Extra groceries")
                if let subtotal = totals.subtotalCents {
                    Text("Extras subtotal \(formatCents(subtotal))")
                        .font(.subheadline.weight(.semibold)).monospacedDigit().foregroundStyle(Color.ink)
                } else {
                    Text("\(formatCents(totals.knownSubtotalCents)) known · \(itemCountText(totals.missingPriceCount)) without a price")
                        .font(.subheadline.weight(.semibold)).monospacedDigit().foregroundStyle(Color.ink)
                }
                Text("Separate from your dinner budget · Before tax and fees")
                    .font(.footnote).foregroundStyle(Color.inkSecondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 16)
            .padding(.top, 24)
            .padding(.bottom, 8)
            if visible.isEmpty {
                Text("All extras picked up.").font(.subheadline).foregroundStyle(Color.inkSecondary)
                    .padding(.horizontal, 16)
            } else {
                PaperList {
                    ForEach(Array(visible.enumerated()), id: \.element.id) { i, item in
                        let pickedUp = model.isChecked(item.checkKey)
                        let quantity = packCountText(item.packs)
                        let rate = item.pricePerPackCents.map { " at \(formatCents($0)) each" } ?? ""
                        if i > 0 { PaperDivider(inset: 58) }
                        HStack(spacing: 0) {
                            ShoppingCheckRow(name: item.name, quantity: quantity + rate, cents: item.totalCents,
                                             on: pickedUp, hasAccessory: true) {
                                model.setChecked(item.checkKey, !pickedUp)
                            }
                            NavigationLink {
                                ExtraGroceryEditor(grocery: item)
                            } label: {
                                Image(systemName: "pencil")
                                    .font(.title3)
                                    .frame(minWidth: 44, minHeight: 44)
                                    .contentShape(Rectangle())
                            }
                            .accessibilityLabel("Edit \(item.name)")
                            .padding(.trailing, 6)
                        }
                    }
                }
            }
        }
    }
}

struct ExtraGroceryEditor: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let grocery: ExtraGrocery?
    @State private var name: String
    @State private var packsText: String
    @State private var priceText: String
    @State private var error: String?
    @FocusState private var focus: Field?
    private enum Field: Hashable { case name, packs, price }

    init(grocery: ExtraGrocery? = nil) {
        self.grocery = grocery
        _name = State(initialValue: grocery?.name ?? "")
        _packsText = State(initialValue: grocery.map { String($0.packs) } ?? "1")
        _priceText = State(initialValue: grocery?.pricePerPackCents.map { AppModel.centsText($0) } ?? "")
    }

    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Grocery").font(.subheadline.weight(.semibold)).accessibilityHidden(true)
                    TextField("Grocery name", text: $name, prompt: fieldPrompt("e.g. Milk"))
                        .focused($focus, equals: .name)
                        .submitLabel(.next)
                        .onSubmit { focus = .packs }
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("Number of packs").font(.subheadline.weight(.semibold)).accessibilityHidden(true)
                    TextField("Number of packs", text: $packsText, prompt: fieldPrompt("e.g. 1"))
                        .keyboardType(.numberPad).focused($focus, equals: .packs)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("Price per pack (optional)").font(.subheadline.weight(.semibold)).accessibilityHidden(true)
                    HStack(spacing: 5) {
                        Text("$").foregroundStyle(Color.inkSecondary).accessibilityHidden(true)
                        TextField("Price per pack in dollars, optional", text: $priceText, prompt: fieldPrompt("e.g. 3.49"))
                            .keyboardType(.decimalPad).focused($focus, equals: .price)
                    }
                }
                if let packs = try? parseWholeQuantity(packsText, min: 1),
                   let cents = try? parseMoneyToCents(priceText) {
                    LabeledContent("Item total", value: formatCents(packs * cents)).monospacedDigit()
                }
            } footer: {
                Text("Extra groceries go on your shopping list and have their own subtotal.")
            }
            .listRowBackground(Color.surface)
            if let error {
                Section { Text(error).foregroundStyle(Color.danger) }.listRowBackground(Color.surface)
            }
            if let grocery {
                Section {
                    Button("Remove grocery", role: .destructive) {
                        do {
                            try model.removeExtraGrocery(id: grocery.id)
                            dismiss()
                        } catch {
                            self.error = error.localizedDescription
                        }
                    }
                }
                .listRowBackground(Color.surface)
            }
        }
        .screenBackground()
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(grocery == nil ? "Add a grocery" : "Edit grocery")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(grocery == nil ? "Add" : "Save") {
                    do {
                        try model.saveExtraGrocery(id: grocery?.id, name: name, packsText: packsText, priceText: priceText)
                        dismiss()
                    } catch {
                        self.error = error.localizedDescription
                    }
                }
            }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                if focus == .packs {
                    Button("Next") { focus = .price }
                } else {
                    Button("Done") { focus = nil }
                }
            }
        }
    }
}
