import SwiftUI

@main
struct PantryPlanApp: App {
    @UIApplicationDelegateAdaptor(PantryAppDelegate.self) private var appDelegate
    @State private var model = AppModel(gatewayDefaults: .standard)

    init() {
        configureNavigationTitles()
        HouseholdDinnerStore.load()
    }

    var body: some Scene {
        WindowGroup {
            KitchenHome()
                #if DEBUG
                .task {
                    guard ProcessInfo.processInfo.arguments.contains("--verify-haiku-pairing"),
                          let library = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first else { return }
                    let result: String
                    if let client = HaikuPairing.savedClient() {
                        do { try await client.checkPairing(); result = "connected" }
                        catch { result = "failed: " + error.localizedDescription }
                    } else { result = "No usable pairing for the current Wi-Fi network" }
                    try? result.write(to: library.appendingPathComponent("haiku-pairing-check.txt"), atomically: true, encoding: .utf8)
                }
                #endif
                .environment(model)
                .tint(Color.action)
        }
    }
}

private enum PlannerRoute: Hashable { case groceries, library }

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var path = NavigationPath()
    @State private var showSettings = false
    @State private var showPrices = false

    var body: some View {
        @Bindable var model = model
        Group {
            if model.storageUnavailable {
                NavigationStack {
                    ScrollView {
                        EmptyStateView(fruit: .apple, title: "Saved groceries unavailable",
                                       message: "Easy Dinners couldn’t open your saved groceries. Try loading them again.") {
                            Button("Try again") { model.retryLoadingSavedData() }
                                .buttonStyle(PrimaryButtonStyle())
                        }
                    }
                    .screenBackground()
                    .navigationTitle("Easy Dinners")
                    .toolbar { closePlanner }
                }
            } else {
                NavigationStack(path: $path) {
                    PlanView(openShoppingList: { path.append(PlannerRoute.groceries) },
                             openPrices: { showPrices = true }, openSettings: { showSettings = true })
                        .toolbar {
                            closePlanner
                            ToolbarItem(placement: .topBarTrailing) {
                                Button("Library", systemImage: "books.vertical") { path.append(PlannerRoute.library) }
                            }
                        }
                        .navigationDestination(for: PlannerRoute.self) { route in
                            switch route {
                            case .groceries:
                                ShopView(openDinners: openDinnersRoot, openPrices: { showPrices = true })
                            case .library:
                                MoreView(openDinners: openDinnersRoot, openSettings: { showSettings = true },
                                         openGroceries: { path.append(PlannerRoute.groceries) })
                            }
                        }
                }
            }
        }
        .sheet(isPresented: $showSettings) { SettingsView().presentedTint() }
        .sheet(isPresented: $showPrices) {
            NavigationStack {
                PricesView()
                    .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { showPrices = false } } }
            }
            .presentedTint()
        }
        .tint(Color.action)
        .alert("Saved data couldn't be read", isPresented: $model.recovered) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Easy Dinners started fresh. A copy of the unreadable data was kept on this device.")
        }
        .overlay(alignment: .top) {
            if model.saveFailed {
                MessageRow(text: "Easy Dinners couldn't save to this device. Export a backup from Library > Settings.", tone: .danger, symbol: "exclamationmark.triangle")
                    .padding(.horizontal, 16)
            }
        }
    }

    private var closePlanner: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button("Done") { dismiss() }
        }
    }

    private func openDinnersRoot() { path = NavigationPath() }
}
