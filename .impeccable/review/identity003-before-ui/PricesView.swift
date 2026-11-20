import SwiftUI

/// Secondary screen: opened from Plan, Shop, Edit week and Settings.
struct PricesView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        List {
            Section {
                Picker("Price source", selection: Binding(get: { model.data.settings.priceMode },
                                                          set: { model.setPriceMode($0) })) {
                    Text("Demo").tag(PriceSource.demo)
                    Text("My recorded").tag(PriceSource.recorded)
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            } footer: {
                Text("Automatic store pricing isn't connected.")
                    .padding(.top, 6)
            }

            if model.data.settings.priceMode == .demo {
                Section {
                    ForEach(model.sample.ingredients) { i in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(i.name).foregroundStyle(Color.ink)
                                Text(i.product.label).font(.footnote).foregroundStyle(Color.inkSecondary)
                            }
                            Spacer()
                            if let p = i.product.priceCents {
                                Text(formatCents(p)).monospacedDigit().foregroundStyle(Color.ink)
                            } else {
                                Badge(text: "No price", tone: .caution)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                    .listRowBackground(Color.surface)
                } header: {
                    PriceSourceBadge(mode: .demo).textCase(nil)
                } footer: {
                    Text("Made-up prices from a fictional store, for trying the app. They are not real and are never used in My recorded mode.")
                }
            } else {
                let recorded = model.sample.ingredients.filter { model.data.priceBook[$0.id]?.priceCents != nil }.count
                Section {
                    ForEach(model.sample.ingredients) { i in
                        NavigationLink {
                            PriceEditor(ingredient: i)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(i.name).foregroundStyle(Color.ink)
                                Text(status(i)).font(.footnote).foregroundStyle(Color.inkSecondary)
                            }
                        }
                    }
                    .listRowBackground(Color.surface)
                } header: {
                    Text("\(recorded) of \(model.sample.ingredients.count) priced")
                } footer: {
                    Text("Anything not recorded stays unknown; demo prices are never filled in. A price is what you saw on that date, not a live price. Stored only on this device.")
                }
            }
        }
        .screenBackground()
        .navigationTitle("Prices")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func status(_ i: Ingredient) -> String {
        guard let e = model.data.priceBook[i.id] else { return "Not recorded" }
        if let p = e.priceCents, let q = e.packageQty, let d = e.observedOn {
            return "\(formatCents(p)) for \(qtyText(q, i.unit)), seen \(dateText(d)) at \(e.store)"
        }
        if let q = e.packageQty { return "Package \(qtyText(q, i.unit)), price not recorded" }
        return "Not recorded"
    }
}

struct PriceEditor: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let ingredient: Ingredient
    @State private var packageText = ""
    @State private var priceText = ""
    @State private var seenOn = Date()
    @State private var store = defaultStoreLabel
    @State private var error: String?
    @State private var loaded = false
    @FocusState private var fieldFocused: Bool

    var body: some View {
        Form {
            Section {
                HStack {
                    TextField("Package size", text: $packageText)
                        .keyboardType(.numberPad)
                        .focused($fieldFocused)
                    Text(ingredient.unit.label).foregroundStyle(Color.inkSecondary)
                }
                HStack {
                    Text("$").foregroundStyle(Color.inkSecondary)
                    TextField("Price", text: $priceText)
                        .keyboardType(.decimalPad)
                        .focused($fieldFocused)
                }
                DatePicker("Date you saw it", selection: $seenOn, in: ...Date(), displayedComponents: .date)
                TextField("Store", text: $store).focused($fieldFocused)
            } footer: {
                Text("A price counts only with its package size and the date you saw it. The store is just a label for your notes, not a connection to that store.")
            }
            .listRowBackground(Color.surface)
            if let error {
                Section { Text(error).foregroundStyle(Color.danger) }.listRowBackground(Color.surface)
            }
            Section {
                Button("Save") {
                    do {
                        try model.savePrice(ingredient.id, packageText: packageText, priceText: priceText, seenOn: seenOn, store: store)
                        dismiss()
                    } catch {
                        self.error = (error as? ValidationError)?.message ?? "Couldn't save."
                    }
                }
                .fontWeight(.semibold)
                if model.data.priceBook[ingredient.id] != nil {
                    Button("Clear recorded price", role: .destructive) { model.clearPrice(ingredient.id); dismiss() }
                }
            }
            .listRowBackground(Color.surface)
        }
        .screenBackground()
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(ingredient.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { fieldFocused = false }
            }
        }
        .onAppear {
            guard !loaded else { return }
            loaded = true
            let e = model.data.priceBook[ingredient.id]
            packageText = e?.packageQty.map(String.init) ?? ""
            priceText = e?.priceCents.map { AppModel.centsText($0) } ?? ""
            store = e?.store ?? model.data.settings.store
            if let d = e?.observedOn {
                let p = d.split(separator: "-").compactMap { Int($0) }
                if p.count == 3, let date = Calendar.current.date(from: DateComponents(year: p[0], month: p[1], day: p[2])) { seenOn = date }
            }
        }
    }
}
