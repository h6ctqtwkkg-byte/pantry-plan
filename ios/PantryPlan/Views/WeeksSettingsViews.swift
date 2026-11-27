import SwiftUI
import UniformTypeIdentifiers

struct SavedWeeksView: View {
    @Environment(AppModel.self) private var model
    let openPlan: () -> Void
    @State private var showSave = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                if model.data.plan != nil {
                    FlatSection {
                        Button { showSave = true } label: { Label("Save this week", systemImage: "bookmark") }
                            .buttonStyle(PrimaryButtonStyle())
                    }
                }
                if model.data.weeks.isEmpty {
                    EmptyStateView(fruit: .berry, title: "No saved weeks yet",
                                   message: model.data.plan == nil ? "Make a plan first, then save it here." : "Save this week to keep its dinners, prices and checklist.") {
                        EmptyView()
                    }
                } else {
                    ForEach(Array(model.data.weeks.enumerated()), id: \.element.id) { i, w in
                        if i > 0 { RowDivider().padding(.leading, 16) }
                        NavigationLink(value: w.id) { weekRow(w) }.buttonStyle(.plain)
                    }
                    RowDivider().padding(.leading, 16)
                    Text("Saved weeks are snapshots kept on this device. Opening one never changes your current plan.")
                        .font(.footnote).foregroundStyle(Color.inkSecondary).fixedSize(horizontal: false, vertical: true)
                        .padding(16)
                }
            }
        }
        .screenBackground()
        .navigationTitle("Saved weeks")
        .navigationDestination(for: String.self) { id in WeekDetailView(weekId: id, openPlan: openPlan) }
        .sheet(isPresented: $showSave) { SaveWeekSheet().presentedTint() }
    }

    private func weekRow(_ w: SavedWeek) -> some View {
        let basket = try? weekBasket(w)
        let packEstimate = basket.flatMap { basket in
            w.packPrices.map { ShoppingPackEstimate(lines: basket.purchaseLines, prices: $0) }
        }
        let estimate = basket.map { dinnerPriceSummary($0, packEstimate: packEstimate) } ?? "—"
        return HStack(spacing: 10) {
            FruitMark(fruit: .berry)
            VStack(alignment: .leading, spacing: 4) {
                Text(w.name).font(.body.weight(.semibold)).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
                Text("\(dateTimeText(w.savedAt)) · \(w.recipeIds.count) \(w.recipeIds.count == 1 ? "dinner" : "dinners") · \(estimate)")
                    .font(.footnote).monospacedDigit().foregroundStyle(Color.inkSecondary).fixedSize(horizontal: false, vertical: true)
                if packEstimate != nil {
                    Badge(text: "Your list prices", tone: .neutral, symbol: "tag")
                } else {
                    PriceSourceBadge(mode: w.priceMode)
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Color.inkSecondary).accessibilityHidden(true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }
}

struct WeekDetailView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let weekId: String
    let openPlan: () -> Void
    @State private var confirmDelete = false
    @State private var showReuse = false
    @State private var planWasReplaced = false

    var body: some View {
        ScrollView {
            if let w = model.data.weeks.first(where: { $0.id == weekId }), let basket = try? weekBasket(w) {
                let productOf: (String) -> Product = { id in w.catalog.ingredients.first { $0.id == id }!.product }
                let packEstimate = w.packPrices.map { ShoppingPackEstimate(lines: basket.purchaseLines, prices: $0) }
                let keys = basket.purchaseLines.map { line in
                    shoppingCheckKey(line, productOf(line.ingredientId), packPrice: packEstimate?.prices[line.ingredientId])
                }
                VStack(alignment: .leading, spacing: 0) {
                    FlatSection(spacing: 4) {
                        Text(w.name).font(.rounded(.title2)).foregroundStyle(Color.ink)
                            .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                        Text("Saved \(dateTimeText(w.savedAt)) · \(w.people) \(w.people == 1 ? "person" : "people") · \(w.recipeIds.count) \(w.recipeIds.count == 1 ? "dinner" : "dinners")")
                            .font(.footnote).foregroundStyle(Color.inkSecondary).fixedSize(horizontal: false, vertical: true)
                    }
                    SummaryField { BudgetLines(basket: basket, mode: w.priceMode, packEstimate: packEstimate) }
                    FlatSection {
                        Button { showReuse = true } label: { Label("Reuse this plan", systemImage: "arrow.counterclockwise") }
                            .buttonStyle(PrimaryButtonStyle())
                        Text("Review it with today's household, budget, pantry and prices first.")
                            .font(.footnote).foregroundStyle(Color.inkSecondary).fixedSize(horizontal: false, vertical: true)
                    }
                    FlatSection(spacing: 0) {
                        SectionTitle("Dinners").padding(.vertical, 8)
                        ForEach(Array(w.catalog.recipes.enumerated()), id: \.offset) { i, r in
                            if i > 0 { RowDivider() }
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Text("\(i + 1)").font(.subheadline.weight(.bold)).monospacedDigit().foregroundStyle(Color.action)
                                Text(r.name).font(.body).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(.vertical, 10)
                            .accessibilityElement(children: .combine)
                        }
                    }
                    if !keys.isEmpty {
                        FlatSection(spacing: 10) {
                            SectionTitle("Checklist")
                            ChecklistProgress(done: keys.filter { model.isChecked($0, week: w.id) }.count, total: keys.count)
                        }
                        ChecklistView(basket: basket, productOf: productOf, week: w.id, packEstimate: packEstimate)
                    }
                    FlatSection(spacing: 10) {
                        NavigationLink {
                            BasketDetailScreen(basket: basket, people: w.people, dinners: w.recipeIds.count,
                                               showStoreStatus: false, productOf: productOf, packEstimate: packEstimate)
                        } label: {
                            Label("Basket details, \(dinnerPriceSummary(basket, packEstimate: packEstimate))", systemImage: "list.bullet")
                        }
                        .buttonStyle(SecondaryButtonStyle())
                        Button(role: .destructive) { confirmDelete = true } label: {
                            Text("Delete week").foregroundStyle(Color.danger)
                        }
                        .buttonStyle(SecondaryButtonStyle())
                    }
                }
            } else {
                EmptyStateView(fruit: .berry, title: "Week not found", message: "This saved week is no longer on this device.") { EmptyView() }
            }
        }
        .screenBackground()
        .navigationTitle("Saved week")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showReuse, onDismiss: {
            // Switch tabs only once the sheet has gone.
            if planWasReplaced {
                planWasReplaced = false
                openPlan()
            }
        }) {
            ReuseSavedPlanView(weekId: weekId, onUsed: { planWasReplaced = true }).presentedTint()
        }
        .confirmationDialog("Delete this saved week?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete week", role: .destructive) { model.deleteWeek(weekId); dismiss() }
        }
    }
}

struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var storeLabel = ""
    @State private var storeMessage: String?
    @State private var gatewayText = ""
    @State private var gatewayMessage: String?
    @State private var exportDoc: BackupDocument?
    @State private var showExporter = false
    @State private var showImporter = false
    @State private var backupMessage: (ok: Bool, text: String)?
    @State private var confirmErase = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    NavigationLink {
                        PricesView()
                    } label: {
                        HStack {
                            Text("Prices")
                            Spacer()
                            PriceSourceBadge(mode: model.data.settings.priceMode)
                        }
                    }
                }
                .listRowBackground(Color.surface)

                Section {
                    TextField("Store", text: $storeLabel, prompt: fieldPrompt("Store"))
                    Button("Save store label") {
                        do { try model.setStoreLabel(storeLabel); storeMessage = "Saved." } catch { storeMessage = (error as? ValidationError)?.message }
                    }
                    if let storeMessage { Text(storeMessage).font(.footnote).foregroundStyle(Color.inkSecondary) }
                } header: {
                    Text("Default store label")
                } footer: {
                    Text("Used for new recorded prices. It's only a label for your notes, not a connection to or affiliation with that store.")
                }
                .listRowBackground(Color.surface)

                Section {
                    TextField("AI gateway address", text: $gatewayText, prompt: fieldPrompt("http://localhost:8787"))
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                    Button("Save AI gateway") {
                        do {
                            try model.setGatewayURL(gatewayText)
                            gatewayMessage = model.aiConnected ? "Saved. Requests go to this gateway when you ask for suggestions." : "AI not connected."
                        } catch {
                            gatewayMessage = (error as? ValidationError)?.message
                        }
                    }
                    if let gatewayMessage { Text(gatewayMessage).font(.footnote).foregroundStyle(Color.inkSecondary) }
                } header: {
                    Text("AI connection (development)")
                } footer: {
                    Text(model.aiConnected ? "A local Easy Dinners gateway is set. Whether it reaches a model depends on how that gateway is configured." : "AI not connected. The regular planner works without it. This app stores no AI keys.")
                }
                .listRowBackground(Color.surface)

                Section {
                    Button("Export backup") {
                        do { let bytes = try model.exportBackup(); exportDoc = BackupDocument(data: bytes); showExporter = true }
                        catch { backupMessage = (false, "Couldn't create the backup.") }
                    }
                    Button("Restore from file") { showImporter = true }
                    if let m = backupMessage {
                        Text(m.text).font(.footnote).foregroundStyle(m.ok ? Color.inkSecondary : Color.danger)
                    }
                } header: {
                    Text("Backup")
                } footer: {
                    Text("Everything is stored only on this device. Export a JSON backup to keep a copy. Restoring replaces current data only if the whole file is valid. Backups use the same format as the Easy Dinners web app, except that a plan using AI-adapted recipes can only be restored in this app.")
                }
                .listRowBackground(Color.surface)

                Section("About this version") {
                    Text("Your plans, pantry and prices stay on this device, with no account. Planning and all price math run here and don't need a server.")
                        .font(.footnote).foregroundStyle(Color.inkSecondary)
                    Text("AI suggestions are optional. Asking sends your request, household size, dinner count, recorded pantry amounts and allowed sample recipes through your gateway to its AI provider. Prices, store orders and AI keys are not included.")
                        .font(.footnote).foregroundStyle(Color.inkSecondary)
                    Text("Dinner estimates use fictional demo prices or prices you recorded. Find store options from the shopping list. Totals exclude tax, fees and deposits. Recipes are unvalidated samples with no nutrition or allergy information.")
                        .font(.footnote).foregroundStyle(Color.inkSecondary)
                    Button("Erase all data on this device", role: .destructive) { confirmErase = true }
                }
                .listRowBackground(Color.surface)
            }
            .screenBackground()
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .onAppear {
                storeLabel = model.data.settings.store
                gatewayText = model.gatewayURLText
            }
            .fileExporter(isPresented: $showExporter, document: exportDoc, contentType: .json,
                          defaultFilename: "pantry-plan-backup-\(localTodayISO())") { result in
                switch result {
                case .success: backupMessage = (true, "Backup saved.")
                case .failure: backupMessage = (false, "Backup wasn't saved.")
                }
            }
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json]) { result in
                switch result {
                case .success(let url):
                    let scoped = url.startAccessingSecurityScopedResource()
                    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                    do {
                        let bytes = try Data(contentsOf: url)
                        try model.importBackup(bytes)
                        backupMessage = (true, "Backup restored.")
                        storeLabel = model.data.settings.store
                    } catch {
                        backupMessage = (false, "Not restored. Your current data is unchanged. \((error as? ValidationError)?.message ?? "The file couldn't be read.")")
                    }
                case .failure:
                    backupMessage = (false, "No file was opened.")
                }
            }
            .confirmationDialog("Erase everything?", isPresented: $confirmErase, titleVisibility: .visible) {
                Button("Erase all data", role: .destructive) { model.eraseAll(); storeLabel = model.data.settings.store }
            } message: {
                Text("Removes your pantry, recorded prices, plan and saved weeks from this device.")
            }
        }
    }
}
