import SwiftUI

/// Where the household is when they open the app: planning on the couch, shopping in an aisle,
/// or cooking at the counter. Each mode has its own layout; the week is shared.
enum KitchenMode: String, CaseIterable, Identifiable {
    case plan, shop, cook
    var id: String { rawValue }
    var title: String {
        switch self {
        case .plan: return "Plan"
        case .shop: return "Shop"
        case .cook: return "Cook"
        }
    }
    var symbol: String {
        switch self {
        case .plan: return "calendar"
        case .shop: return "cart"
        case .cook: return "frying.pan"
        }
    }
}

struct KitchenHome: View {
    @AppStorage("sundayPilot.week.v1") private var savedWeek = Data()
    @State private var mode: KitchenMode = KitchenMode(rawValue: KitchenLaunch.value("ppMode") ?? "") ?? .plan
    @State private var cookRecipe: String? = KitchenLaunch.value("ppCookRecipe")
    @State private var showLibrary = KitchenLaunch.value("ppSheet") == "library"
    @State private var showPlanner = KitchenLaunch.value("ppSheet") == "planner"
    #if DEBUG && targetEnvironment(simulator)
    @State private var showPrevious = KitchenLaunch.value("ppSheet") == "previous-plans"
    #endif
    @State private var showHaiku = false
    @State private var showRepeatDinners = false
    #if DEBUG && targetEnvironment(simulator)
    @State private var fixture: SundayWeek?
    #endif
    @State private var loadError: String?
    @State private var planningError: String?
    @AppStorage("kitchen.introSeen.v1") private var introSeen = false
    @State private var showIntro = false
    @AppStorage("kitchen.rhythm.v1") private var rhythmData = Data()
    @AppStorage("kitchen.weeklyReminder.v1") private var reminderOn = false
    @Environment(\.scenePhase) private var scenePhase
    /// Watched so a new or changed household dinner redraws the week.
    @AppStorage(HouseholdDinner.storageKey) private var householdDinnersData = Data()
    @AppStorage(PantrySnapshotBuilder.shoppingKey) private var shoppingData = Data()
    @AppStorage(PilotProgress.enabledKey) private var pilotEnabled = false
    @AppStorage(PilotProgress.storageKey) private var pilotData = Data()

    private var rhythm: KitchenRhythm { KitchenRhythm.decode(rhythmData) }

    private var week: SundayWeek? {
        #if DEBUG && targetEnvironment(simulator)
        if let fixture { return fixture }
        #endif
        return try? JSONDecoder().decode(SundayWeek.self, from: savedWeek)
    }

    var body: some View {
        let _ = householdDinnersData
        Group {
            if let week {
                switch mode {
                case .plan:
                    PlanScreen(week: week, save: save, openLibrary: { showLibrary = true },
                               openShop: { mode = .shop }, openCook: { id in cookRecipe = id; mode = .cook },
                               rhythm: rhythm, updateRhythm: { rhythmData = $0.encoded() },
                               startNextWeek: { startNextWeek() }, repeatDinners: { showRepeatDinners = true }, skipAWeek: skipAWeek)
                case .shop:
                    ShopScreen(week: week, openCook: { mode = .cook }, save: save)
                case .cook:
                    CookScreen(week: week, save: save, selection: $cookRecipe, openPlan: { mode = .plan })
                }
            } else if let loadError {
                ContentUnavailableView {
                    Label("Week unavailable", systemImage: "calendar")
                } description: { Text(loadError) } actions: {
                    Button("Open saved weeks") { showLibrary = true }
                }
            } else {
                ProgressView("Preparing your dinners")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.canvas.ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 0) { if week != nil { ModeBar(mode: $mode) } }
        .task {
            #if DEBUG && targetEnvironment(simulator)
            if let scenario = KitchenLaunch.value("ppSprintScenario") {
                do { fixture = try KitchenSprintFixtures.week(scenario) }
                catch { loadError = error.localizedDescription }
                return
            }
            #endif
            if savedWeek.isEmpty {
                var starter = SundayWeek()
                starter.startedAt = KitchenClock.now
                do { try starter.generate(); save(starter) }
                catch { loadError = error.localizedDescription }
            } else if var week, week.startedAt == nil {
                // Weeks saved before start dates existed begin counting today.
                week.startedAt = KitchenClock.now
                save(week)
            } else if week == nil {
                loadError = "Your saved dinners couldn’t be opened. Saved weeks and backups are still in Saved weeks."
            }
            #if DEBUG
            switch KitchenLaunch.value("ppAction") {
            case "next-week": startNextWeek()
            case "skip": skipAWeek()
            case "week-done":
                if var week { week.cooked = Set(week.slots); save(week) }
            default: break
            }
            #endif
            let sheet = KitchenLaunch.value("ppSheet")
            // No tutorial at launch: research shows people skip them and find the app no easier.
            // Plan's three-step card teaches in place; the guide stays under Help and more.
            if sheet == "intro" { showIntro = true }
        }
        .sheet(isPresented: $showLibrary) {
            LibrarySheet(rhythm: rhythm, previousWeeks: week?.previousWeeks ?? [],
                         openPlanner: { showLibrary = false; showPlanner = true },
                         openHaiku: { showLibrary = false; showHaiku = true },
                         openIntro: { showLibrary = false; showIntro = true })
                .presentationDetents([.medium, .large])
        }
        #if DEBUG && targetEnvironment(simulator)
        .sheet(isPresented: $showPrevious) {
            NavigationStack {
                PreviousWeeksView(weeks: week?.previousWeeks ?? [])
                    .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { showPrevious = false } } }
            }
            .presentedTint()
        }
        #endif
        .sheet(isPresented: $showHaiku) { HaikuPairingView() }
        .sheet(isPresented: $showRepeatDinners) {
            if let week { RepeatDinnersSheet(week: week) { startNextWeek(keeping: $0) } }
        }
        .fullScreenCover(isPresented: $showIntro) {
            IntroGuide { introSeen = true; showIntro = false }
        }
        .fullScreenCover(isPresented: $showPlanner) { RootView().presentedTint() }
        .alert("Couldn’t plan next week", isPresented: Binding(
            get: { planningError != nil }, set: { if !$0 { planningError = nil } }
        )) {
            Button("OK") { planningError = nil }
        } message: { Text(planningError ?? "") }
        // The widget, Watch, Lock Screen count and household list follow every change to the week or list.
        .task(id: "\(savedWeek.hashValue)-\(shoppingData.hashValue)-\(householdDinnersData.hashValue)") {
            DeviceBridge.publish(PantrySnapshotBuilder.make(week: week, recordData: shoppingData))
        }
        .onChange(of: savedWeek, initial: true) { recordPilotProgress() }
        .onChange(of: shoppingData) { recordPilotProgress() }
        .onChange(of: pilotEnabled) {
            if pilotEnabled { recordPilotProgress() } else { pilotData = Data() }
        }
        // While open, pick up ticks made on another phone in the household.
        .task(id: scenePhase == .active) {
            while scenePhase == .active && !Task.isCancelled {
                try? await Task.sleep(for: .seconds(20))
                await DeviceBridge.pullHouseholdTicks()
            }
        }
        // Widget taps open the matching mode: pantryplan://cook, pantryplan://shop, pantryplan://plan.
        .onOpenURL { url in
            guard url.scheme == PantryShared.urlScheme, let target = KitchenMode(rawValue: url.host ?? "") else { return }
            mode = target
        }
        // Only the next reminder is ever pending; opening the app schedules the one after.
        .task(id: "\(reminderOn)-\(week?.shoppingDay?.rawValue ?? 0)-\(rhythm.skippedUntil?.timeIntervalSince1970 ?? 0)-\(scenePhase == .active)") {
            guard scenePhase == .active else { return }
            await WeeklyReminder.refresh(enabled: reminderOn, shoppingDay: week?.shoppingDay, skippedUntil: rhythm.skippedUntil)
        }
    }

    /// Saves next week, already planned, and marks it ready for the household to look over.
    private func startNextWeek(keeping: Set<String> = []) {
        guard let week else { return }
        do {
            let next = try week.readyNextWeek(after: try? week.groceryMenu(), keeping: keeping, now: KitchenClock.now)
            var updated = rhythm
            updated.weeksPlanned += 1
            updated.skippedUntil = nil
            updated.readyWeekID = next.id
            rhythmData = updated.encoded()
            save(next)
            mode = .plan
            UIAccessibility.post(notification: .announcement, argument: "Next week is ready. \(next.slots.count) dinners.")
        } catch {
            planningError = error.localizedDescription
        }
    }

    /// A week off: no shopping prompt and no reminder for seven days. Nothing is lost.
    private func skipAWeek() {
        var updated = rhythm
        updated.skippedUntil = Calendar.current.date(byAdding: .day, value: 7, to: KitchenClock.now)
        rhythmData = updated.encoded()
    }

    private func save(_ week: SundayWeek) {
        #if DEBUG && targetEnvironment(simulator)
        if fixture != nil { fixture = week; return }
        #endif
        if let data = try? JSONEncoder().encode(week) { savedWeek = data }
    }

    private func recordPilotProgress() {
        guard pilotEnabled, let week else { return }
        let checked: Bool
        if let basket = (try? week.groceryMenu())?.basket {
            let key = SundayShoppingRecord.key(weekID: week.id, basket: basket)
            let ids = SundayShoppingRecord.read(shoppingData, for: key).checked
            checked = basket.purchaseLines.contains { ids.contains($0.id) }
        } else { checked = false }
        var progress = PilotProgress.decode(pilotData)
        progress.observe(weekID: week.id, accepted: week.dinnersConfirmed == true, usedList: checked || week.pickup != nil,
                         cooked: week.cooked?.isEmpty == false, now: Date())
        let updated = progress.encoded()
        if updated != pilotData { pilotData = updated }
    }
}

/// Three large thumb targets at the bottom of every mode.
private struct ModeBar: View {
    @Binding var mode: KitchenMode
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: 6) {
            ForEach(KitchenMode.allCases) { item in
                let selected = item == mode
                Button {
                    mode = item
                } label: {
                    Group {
                        if typeSize.isAccessibilitySize {
                            Text(item.title)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                                .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                        } else {
                            Label(item.title, systemImage: item.symbol)
                        }
                    }
                    .font(.system(.subheadline, design: .rounded, weight: .bold))
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .foregroundStyle(selected ? Color.onAction : Color.ink)
                    .background(selected ? Color.actionFill : Color.clear, in: Capsule())
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? [.isSelected, .isButton] : .isButton)
                .accessibilityLabel(item.title + " mode")
            }
        }
        .padding(6)
        .background(Color.surface, in: Capsule())
        .overlay(Capsule().strokeBorder(Color.hairline, lineWidth: 1))
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .padding(.bottom, 4)
        .background(Color.canvas.opacity(0.94).ignoresSafeArea(edges: .bottom))
    }
}

/// Everything outside this week's plan, shop and cook loop.
private struct LibrarySheet: View {
    let rhythm: KitchenRhythm
    let previousWeeks: [PreviousWeek]
    let openPlanner: () -> Void
    let openHaiku: () -> Void
    let openIntro: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button(action: openIntro) {
                        LibraryRow(symbol: "questionmark.circle", title: "How Easy Dinners works",
                                   detail: "A short guide to planning, shopping and cooking")
                    }
                    NavigationLink {
                        AppPrivacyPolicyView()
                    } label: {
                        Label("Privacy policy", systemImage: "hand.raised")
                            .frame(minHeight: 44)
                    }
                }
                .listRowBackground(Color.surface)
                Section {
                    NavigationLink {
                        PreviousWeeksView(weeks: previousWeeks)
                    } label: {
                        Label("Previous plans", systemImage: "calendar")
                            .frame(minHeight: 44)
                    }
                    Text("\(rhythm.weeksPlanned) \(rhythm.weeksPlanned == 1 ? "week" : "weeks") planned, \(rhythm.shoppedCount) shopped from the list")
                        .font(.body.weight(.semibold)).foregroundStyle(Color.ink)
                } header: { Text("Your weeks") } footer: {
                    Text("Counted on this phone only, and never sent anywhere. Skipped weeks don’t count against you.")
                }
                .listRowBackground(Color.surface)
                KitchenBackupSection()
                PilotFeedbackSection()
                Section {
                    Button(action: openPlanner) {
                        LibraryRow(symbol: "slider.horizontal.3", title: "Detailed planner",
                                   detail: "The original planner: past weeks, recorded prices, its own backups and AI meal review")
                    }
                    Button(action: openHaiku) {
                        LibraryRow(symbol: "link", title: "Connect food suggestions",
                                   detail: "Pair Claude Haiku on your Mac so typed food requests can be matched")
                    }
                } header: { Text("Advanced") }
                .listRowBackground(Color.surface)
                Section {
                    Text("Estimated costs use example prices. Your Walmart total is only what you enter from your own cart.")
                        .font(.footnote).foregroundStyle(Color.inkSecondary)
                }
                .listRowBackground(Color.clear)
            }
            .screenBackground()
            .navigationTitle("Help and more").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .presentedTint()
    }
}

private struct PilotFeedbackSection: View {
    @AppStorage(PilotProgress.enabledKey) private var enabled = false
    @AppStorage(PilotProgress.storageKey) private var data = Data()

    var body: some View {
        Section {
            Toggle("Track my pilot progress", isOn: $enabled)
            if enabled {
                ShareLink(item: PilotProgress.decode(data).report) {
                    Label("Share pilot summary", systemImage: "square.and.arrow.up")
                }
            }
        } header: { Text("Household pilot") } footer: {
            Text("Counts accepted plans, shopping list use and cooked dinners on this phone. Share the counts when you choose. Turning tracking off clears them.")
        }
    }
}

private struct PreviousWeeksView: View {
    let weeks: [PreviousWeek]

    var body: some View {
        Group {
            if weeks.isEmpty {
                ContentUnavailableView("No previous plans yet", systemImage: "calendar",
                                       description: Text("Your current dinners will appear here when you start a new week."))
            } else {
                List(weeks) { week in
                    NavigationLink {
                        details(week)
                    } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            Text((week.started ?? week.archived).formatted(date: .abbreviated, time: .omitted))
                                .font(.headline)
                            Text("\(week.dinners.count) dinners for \(week.people)")
                                .font(.subheadline).foregroundStyle(Color.inkSecondary)
                        }
                        .frame(minHeight: 44)
                    }
                }
            }
        }
        .screenBackground()
        .navigationTitle("Previous plans").navigationBarTitleDisplayMode(.inline)
    }

    private func details(_ week: PreviousWeek) -> some View {
        List {
            Section("Dinners") {
                ForEach(week.dinners) { dinner in
                    if dinner.cooked { Label(dinner.name, systemImage: "checkmark.circle").accessibilityValue("Cooked") }
                    else { Text(dinner.name) }
                }
            }
            if let cents = week.exampleTotal {
                Section("Shopping estimate") {
                    Text("\(formatCents(cents)) · example prices")
                }
            }
        }
        .screenBackground()
        .navigationTitle((week.started ?? week.archived).formatted(date: .abbreviated, time: .omitted))
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct LibraryRow: View {
    let symbol: String
    let title: String
    let detail: String
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: symbol).font(.title3).foregroundStyle(Color.action).frame(width: 30)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.body.weight(.semibold)).foregroundStyle(Color.ink)
                Text(detail).font(.subheadline).foregroundStyle(Color.inkSecondary)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.footnote).foregroundStyle(Color.inkSecondary)
                .accessibilityHidden(true)
        }
        .frame(minHeight: 56)
        .contentShape(Rectangle())
    }
}

/// A three-card first-run guide: what each mode is for, in one sentence each. Skippable, and reopened
/// from Saved weeks and help.
private struct IntroGuide: View {
    let finish: () -> Void
    @State private var page = 0

    private let cards: [(symbol: String, title: String, text: String)] = [
        ("calendar", "Plan", "Easy Dinners suggests dinners for the week. Swap any you don’t want, and tap a dinner to see how to cook it."),
        ("cart", "Shop", "Check items off as you shop in the store, or add them all to your Walmart cart at once."),
        ("frying.pan", "Cook", "Follow one step at a time, in big letters. Your screen stays on while you cook."),
    ]

    var body: some View {
        VStack(spacing: 24) {
            HStack {
                Spacer()
                Button("Skip", action: finish).font(.body.weight(.semibold)).frame(minWidth: 44, minHeight: 44)
            }
            TabView(selection: $page) {
                ForEach(cards.indices, id: \.self) { index in
                    let card = cards[index]
                    VStack(spacing: 20) {
                        Image(systemName: card.symbol)
                            .font(.system(size: 54, weight: .semibold))
                            .foregroundStyle(Color.onAction)
                            .frame(width: 120, height: 120)
                            .background(Color.actionFill, in: Circle())
                            .accessibilityHidden(true)
                        Text(card.title).font(.numeral(.largeTitle)).foregroundStyle(Color.ink)
                            .accessibilityAddTraits(.isHeader)
                        Text(card.text).font(.title3).multilineTextAlignment(.center)
                            .foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.horizontal, 12)
                    .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            HStack(spacing: 8) {
                ForEach(cards.indices, id: \.self) { index in
                    Capsule().fill(index == page ? Color.actionFill : Color.inputEdge)
                        .frame(width: index == page ? 28 : 10, height: 10)
                }
            }
            .accessibilityElement()
            .accessibilityLabel("Page \(page + 1) of \(cards.count)")
            Button(page == cards.count - 1 ? "Get started" : "Next") {
                if page == cards.count - 1 { finish() } else { withAnimation { page += 1 } }
            }
            .buttonStyle(KitchenPrimaryStyle())
        }
        .padding(.horizontal, 18).padding(.vertical, 12)
        .background(Color.canvas.ignoresSafeArea())
        .presentedTint()
    }
}


/// Save everything the kitchen keeps on this phone to a file, or restore it from one.
/// A restore is checked in full, and confirmed, before anything here is replaced.
private struct KitchenBackupSection: View {
    @State private var file: URL?
    @State private var importing = false
    @State private var pending: KitchenBackup?
    @State private var message: String?

    var body: some View {
        Section {
            if let file {
                ShareLink(item: file) {
                    LibraryRow(symbol: "square.and.arrow.up", title: "Save a kitchen backup",
                               detail: "This week, your own dinners, prices you recorded and your weeks, as one file")
                }
            }
            Button { importing = true } label: {
                LibraryRow(symbol: "square.and.arrow.down", title: "Restore a kitchen backup",
                           detail: "Checks the file first and asks before replacing anything")
            }
            if let message { Text(message).font(.footnote).foregroundStyle(Color.inkSecondary) }
        } header: { Text("Kitchen backup") }
        .listRowBackground(Color.surface)
        .task { file = try? KitchenBackupFile.write() }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            guard case .success(let url) = result else { return }
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            do {
                pending = try KitchenBackup.read(try Data(contentsOf: url))
                message = nil
            } catch {
                message = (error as? ValidationError)?.message ?? "That file couldn’t be opened."
            }
        }
        .confirmationDialog("Replace this phone’s kitchen with the backup?", isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }),
                            titleVisibility: .visible) {
            Button("Replace with backup", role: .destructive) {
                if let pending { KitchenBackupFile.apply(pending); message = "Restored the backup from \(pending.exportedAt.formatted(date: .abbreviated, time: .shortened))." }
                pending = nil
            }
        } message: {
            if let pending {
                Text("From \(pending.exportedAt.formatted(date: .abbreviated, time: .shortened)): \(pending.week.slots.count) dinners, \(pending.householdDinners.count) of your own dinners, \(pending.priceMemory.prices.count) recorded prices. This week on this phone is replaced.")
            }
        }
    }
}

enum KitchenBackupFile {
    static let weekKey = "sundayPilot.week.v1"
    static let rhythmKey = "kitchen.rhythm.v1"

    static func current() -> KitchenBackup? {
        let defaults = UserDefaults.standard
        guard let data = defaults.data(forKey: weekKey), let week = try? JSONDecoder().decode(SundayWeek.self, from: data) else { return nil }
        let checked = (try? week.groceryMenu()).map { menu in
            let key = SundayShoppingRecord.key(weekID: week.id, basket: menu.basket)
            return SundayShoppingRecord.read(defaults.data(forKey: PantrySnapshotBuilder.shoppingKey), for: key)
                .checked.intersection(menu.basket.purchaseLines.map(\.id))
        }
        return KitchenBackup(exportedAt: Date(), week: week, householdDinners: SundayPilot.householdDinners,
                             priceMemory: PriceMemory.decode(defaults.data(forKey: PriceMemory.storageKey) ?? Data()),
                             rhythm: KitchenRhythm.decode(defaults.data(forKey: rhythmKey) ?? Data()), checkedGroceries: checked)
    }

    /// Writes the backup to a temporary file for the share sheet.
    static func write() throws -> URL? {
        guard let backup = current() else { return nil }
        let day = backup.exportedAt.formatted(.iso8601.year().month().day())
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Easy Dinners kitchen \(day).json")
        try backup.encoded().write(to: url, options: .atomic)
        return url
    }

    /// Replaces this phone's kitchen with an already-checked backup.
    static func apply(_ backup: KitchenBackup) {
        let defaults = UserDefaults.standard
        guard let weekData = try? JSONEncoder().encode(backup.week) else { return }
        HouseholdDinnerStore.save(backup.householdDinners)
        if let checked = backup.checkedGroceries, let menu = try? backup.week.groceryMenu() {
            let key = SundayShoppingRecord.key(weekID: backup.week.id, basket: menu.basket)
            let record = SundayShoppingRecord(listKey: key, checked: checked)
            if let data = try? JSONEncoder().encode(record) { defaults.set(data, forKey: PantrySnapshotBuilder.shoppingKey) }
        }
        defaults.set(backup.priceMemory.encoded(), forKey: PriceMemory.storageKey)
        defaults.set(backup.rhythm.encoded(), forKey: rhythmKey)
        defaults.set(weekData, forKey: weekKey)
    }
}
