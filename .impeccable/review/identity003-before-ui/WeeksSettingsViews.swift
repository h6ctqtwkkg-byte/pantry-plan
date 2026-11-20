import SwiftUI
import UniformTypeIdentifiers

struct SavedWeeksView: View {
    @Environment(AppModel.self) private var model
    @State private var showSave = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if model.data.plan != nil {
                    Button { showSave = true } label: { Label("Save this week", systemImage: "bookmark") }
                        .buttonStyle(PrimaryButtonStyle())
                }
                if model.data.weeks.isEmpty {
                    EmptyStateView(symbol: "bookmark", title: "No saved weeks yet",
                                   message: model.data.plan == nil ? "Make a plan first, then save it here." : "Save this week to keep its dinners, prices and checklist.") {
                        EmptyView()
                    }
                } else {
                    Surface(spacing: 0) {
                        ForEach(Array(model.data.weeks.enumerated()), id: \.element.id) { i, w in
                            if i > 0 { Divider().overlay(Color.hairline) }
                            NavigationLink(value: w.id) { weekRow(w) }.buttonStyle(.plain)
                        }
                    }
                    Text("Saved weeks are snapshots kept on this device. Opening one never changes your current plan.")
                        .font(.footnote).foregroundStyle(Color.inkSecondary).fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 4)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .screenBackground()
        .navigationTitle("Saved")
        .navigationDestination(for: String.self) { id in WeekDetailView(weekId: id) }
        .sheet(isPresented: $showSave) { SaveWeekSheet() }
    }

    private func weekRow(_ w: SavedWeek) -> some View {
        let total = (try? weekBasket(w)).map(basketTotalText) ?? "—"
        return HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text(w.name).font(.body.weight(.semibold)).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
                Text("\(dateTimeText(w.savedAt)) · \(w.recipeIds.count) \(w.recipeIds.count == 1 ? "dinner" : "dinners") · \(total)")
                    .font(.footnote).monospacedDigit().foregroundStyle(Color.inkSecondary).fixedSize(horizontal: false, vertical: true)
                PriceSourceBadge(mode: w.priceMode)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(Color.inkSecondary).accessibilityHidden(true)
        }
        .padding(.vertical, 10)
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }
}

struct WeekDetailView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let weekId: String
    @State private var confirmDelete = false

    var body: some View {
        ScrollView {
            if let w = model.data.weeks.first(where: { $0.id == weekId }), let basket = try? weekBasket(w) {
                let productOf: (String) -> Product = { id in w.catalog.ingredients.first { $0.id == id }!.product }
                let keys = basket.purchaseLines.map { checkKey($0, productOf($0.ingredientId)) }
                VStack(alignment: .leading, spacing: 14) {
                    Surface(spacing: 8) {
                        Text(w.name).font(.title2.weight(.bold)).foregroundStyle(Color.ink)
                            .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                        Text("Saved \(dateTimeText(w.savedAt)) · \(w.people) \(w.people == 1 ? "person" : "people") · \(w.recipeIds.count) \(w.recipeIds.count == 1 ? "dinner" : "dinners")")
                            .font(.footnote).foregroundStyle(Color.inkSecondary).fixedSize(horizontal: false, vertical: true)
                        PriceSourceBadge(mode: w.priceMode)
                    }
                    BudgetStatusCard(basket: basket)
                    Surface(spacing: 8) {
                        SectionTitle("Dinners")
                        ForEach(Array(w.catalog.recipes.enumerated()), id: \.offset) { i, r in
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Text("\(i + 1)").font(.footnote.weight(.semibold)).monospacedDigit().foregroundStyle(Color.brand)
                                Text(r.name).font(.subheadline).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                    if !keys.isEmpty {
                        Surface { ChecklistProgress(done: keys.filter { model.isChecked($0, week: w.id) }.count, total: keys.count) }
                        ChecklistView(basket: basket, productOf: productOf, week: w.id)
                    }
                    NavigationLink {
                        BasketDetailScreen(basket: basket, people: w.people, dinners: w.recipeIds.count, showStoreStatus: false, productOf: productOf)
                    } label: {
                        Label("See basket details", systemImage: "list.bullet.rectangle")
                    }
                    .buttonStyle(SecondaryButtonStyle())
                    Button(role: .destructive) { confirmDelete = true } label: {
                        Text("Delete week").foregroundStyle(Color.danger)
                    }
                    .buttonStyle(SecondaryButtonStyle())
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            } else {
                EmptyStateView(symbol: "bookmark.slash", title: "Week not found", message: "This saved week is no longer on this device.") { EmptyView() }
                    .padding(16)
            }
        }
        .screenBackground()
        .navigationTitle("Saved week")
        .navigationBarTitleDisplayMode(.inline)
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
                    TextField("Store", text: $storeLabel)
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
                    TextField("http://localhost:8787", text: $gatewayText)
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
                    Text(model.aiConnected ? "A local Pantry Plan gateway is set. Whether it reaches a model depends on how that gateway is configured." : "AI not connected. The regular planner works without it. This app stores no AI keys.")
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
                    Text("Everything is stored only on this device. Export a JSON backup to keep a copy. Restoring replaces current data only if the whole file is valid. Backups use the same format as the Pantry Plan web app, except that a plan using AI-adapted recipes can only be restored in this app.")
                }
                .listRowBackground(Color.surface)

                Section("About this version") {
                    Text("Your plans, pantry and prices stay on this device, with no account. Planning and all price math run here and don't need a server.")
                        .font(.footnote).foregroundStyle(Color.inkSecondary)
                    Text("AI suggestions are optional. If you connect a gateway and ask for suggestions, your request and the allowed sample recipes go through that gateway to its hosted AI provider. This app stores no AI keys.")
                        .font(.footnote).foregroundStyle(Color.inkSecondary)
                    Text("No store is connected, and there are no live prices or checkout. Prices are either fictional demo values or prices you recorded. Totals exclude tax, fees and deposits. Recipes are unvalidated samples with no nutrition or allergy information.")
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
