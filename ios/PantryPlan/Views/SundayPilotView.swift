import SwiftUI

/// Plan mode: the week as color-blocked dinners under one cost block, with Generate on top.
struct PlanScreen: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let week: SundayWeek
    let save: (SundayWeek) -> Void
    let openLibrary: () -> Void
    let openShop: () -> Void
    let openCook: (String) -> Void
    let rhythm: KitchenRhythm
    let updateRhythm: (KitchenRhythm) -> Void
    let startNextWeek: () -> Void
    let repeatDinners: () -> Void
    let skipAWeek: () -> Void
    @State private var editing: SetupRequest? = KitchenLaunch.value("ppSheet") == "household" ? SetupRequest(draft: nil, startWithFoods: false) : nil
    @State private var afterShoppingTarget: Recipe?
    @State private var discovery: DiscoveryRequest? = KitchenLaunch.value("ppSheet") == "ideas" ? .init(text: KitchenLaunch.value("ppDinnerRequest") ?? "") : nil
    @State private var addingDinner = KitchenLaunch.value("ppSheet") == "custom"
    @State private var choosing = KitchenLaunch.value("ppSheet") == "choose"
    @State private var scheduling = false
    @State private var error: String?
    @State private var undo: UndoNote?
    /// True while a finger is on the undo bar, which pauses its timer.
    @State private var undoHeld = false
    @State private var undoDrag: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @AppStorage(PantrySnapshotBuilder.shoppingKey) private var shoppingData = Data()
    @AppStorage(PriceMemory.storageKey) private var recordedPrices = Data()

    private var menu: SundayMenu? { try? week.currentMenu() }
    private var canEditDinners: Bool { week.pickup == nil }
    @State private var discoveryExit: DiscoveryExit?
    private enum DiscoveryExit { case manual, pantry(String) }
    @State private var pantryRequest: PlanPantryRequest?

    private func finishDiscovery() {
        switch discoveryExit {
        case .manual: choosing = true
        case .pantry(let search): pantryRequest = PlanPantryRequest(search: search)
        case nil: break
        }
        discoveryExit = nil
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if typeSize.isAccessibilitySize {
                    Kicker("This week")
                    VStack(alignment: .leading, spacing: 8) { discoveryButtons }
                    rhythmMoment
                    householdControls
                } else {
                    VStack(alignment: .leading, spacing: 10) {
                        Kicker("This week")
                        householdControls
                    }
                    rhythmMoment
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 8) { discoveryButtons }
                        VStack(alignment: .leading, spacing: 8) { discoveryButtons }
                    }
                }
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) { weekTools }
                    VStack(alignment: .leading, spacing: 8) { weekTools }
                }
                VStack(spacing: 10) {
                    let nextUp = week.slots.first { week.cooked?.contains($0) != true }
                    ForEach(Array(week.slots.enumerated()), id: \.offset) { index, id in
                        if let recipe = SundayPilot.catalog.recipes.first(where: { $0.id == id }) {
                            DinnerTile(number: index + 1, recipe: recipe, day: week.dinnerDays?[id],
                                       favorite: week.favorites.contains(id),
                                       cooked: week.cooked?.contains(id) == true,
                                       nextUp: id == nextUp,
                                       canSwap: week.cooked?.contains(id) != true,
                                       swap: {
                                           if currentStep >= .cook && week.cooked?.contains(id) != true {
                                               afterShoppingTarget = recipe
                                           } else { discovery = DiscoveryRequest(target: .replace(id)) }
                                       },
                                       cook: { openCook(id) })
                        }
                    }
                }
                VStack(alignment: .leading, spacing: 8) { secondaryActions }
            }
            .padding(.horizontal, 18).padding(.top, 8).padding(.bottom, 28)
        }
        .scrollContentBackground(.hidden)
        .background(Color.canvas.ignoresSafeArea())
        .overlay(alignment: .bottom) { undoToast }
        .onAppear(perform: includeEveryDinner)
        .onChange(of: week) { _, _ in includeEveryDinner() }
        .sheet(item: $editing) { request in
            let draft = request.draft ?? week
            NavigationStack {
                SundaySetupView(initial: draft, startWithFoods: request.startWithFoods, openPantry: request.openPantry,
                                planNextWeek: draft.slots.isEmpty ? nil : { editing = nil; startNextWeek() },
                                skipAWeek: draft.slots.isEmpty ? nil : { editing = nil; skipAWeek() }) { updated in
                    if week.pickup != nil && (updated.people != week.people || updated.pantry != week.pantry || updated.slots != week.slots) {
                        editing = nil
                        error = "Groceries are confirmed for this week. Use Swap to change dinner or start a new week to change the household."
                    } else {
                        undo = nil
                        save(updated)
                        editing = nil
                    }
                }
                .navigationTitle(draft.slots.isEmpty ? "Next week" : "Your household")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { editing = nil } } }
            }
            .presentedTint()
        }
        .sheet(item: $discovery, onDismiss: finishDiscovery) { request in
            DinnerDiscoverySheet(week: week, target: request.target, initialText: request.text,
                                 updatePreferences: save, useDinners: chooseDinners,
                                 openManualPicker: { discoveryExit = .manual; discovery = nil },
                                 openPantry: { discoveryExit = .pantry($0); discovery = nil })
        }
        .sheet(item: $pantryRequest) { request in
            PlanPantrySheet(week: week, search: request.search) { pantry in
                guard week.pickup == nil else { return }
                var updated = week
                updated.pantry = pantry
                save(updated)
            }
        }
        .sheet(isPresented: $addingDinner) {
            NavigationStack {
                HouseholdDinnerEditor(original: nil, inThisWeek: false,
                                      canAddToWeek: canEditDinners && week.slots.count < DinnerLimits.maxDinners) { dinner, addToWeek in
                    if addToWeek { chooseDinners(week.slots + [dinner.id]) }
                    else { UIAccessibility.post(notification: .announcement, argument: "\(dinner.name) saved to Your dinners.") }
                }
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { addingDinner = false } } }
            }
            .presentedTint()
        }
        .sheet(isPresented: $choosing) { ChooseDinnersSheet(week: week, apply: chooseDinners) }
        .sheet(isPresented: $scheduling) {
            DinnerScheduleSheet(week: week) { updated in
                if updated.dinnerDays != week.dinnerDays { hideUndo(); save(updated) }
            }
        }
        .sheet(item: $afterShoppingTarget) { recipe in
            AfterShoppingSheet(week: week, target: recipe.id, save: save) { id in openCook(id) }
        }
        .alert("Couldn’t update dinners", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("OK") { error = nil }
        } message: { Text(error ?? "") }
        .task {
            #if DEBUG
            if KitchenLaunch.value("ppSheet") == "swap", !week.slots.isEmpty {
                discovery = DiscoveryRequest(target: .replace(week.slots[min(2, week.slots.count - 1)]))
            }
            // Test hooks call the same actions the buttons call.
            switch KitchenLaunch.value("ppAction") {
            case "generate": generateDinners()
            case "swap":
                if week.slots.count > 2,
                   let option = try? DinnerDiscovery.recommendations(for: DinnerRequest(), week: week,
                                                                    target: .replace(week.slots[2])).first {
                    chooseDinners(option.slots)
                }
            case "undo-generate":
                generateDinners()
                try? await Task.sleep(for: .seconds(1))
                if let undo { restore(undo) }
            default: break
            }
            #endif
        }
    }

    @ViewBuilder private var discoveryButtons: some View {
        if canEditDinners {
            Button { discovery = DiscoveryRequest() } label: {
                mastheadLabel("Find dinners for me", symbol: "magnifyingglass")
            }
            .buttonStyle(ChipStyle())
            .accessibilityHint("Shows dinner suggestions for your household")
            Button { choosing = true } label: {
                mastheadLabel("Browse all", symbol: "list.bullet")
            }
            .buttonStyle(ChipStyle())
            .accessibilityLabel("Browse all dinners")
        }
    }

    @ViewBuilder private var weekTools: some View {
        Button { addingDinner = true } label: {
            mastheadLabel("Add your own", symbol: "plus")
        }
        .buttonStyle(ChipStyle())
        .accessibilityLabel("Add your own dinner")
        Menu {
            Button("Dinner days", systemImage: "calendar") { scheduling = true }
            if canEditDinners {
                Button("Food at home", systemImage: "cabinet") { pantryRequest = PlanPantryRequest(search: "") }
            }
        } label: {
            mastheadLabel("Days and pantry", symbol: "ellipsis.circle")
        }
        .buttonStyle(ChipStyle())
    }

    @ViewBuilder private func mastheadLabel(_ title: String, symbol: String) -> some View {
        if typeSize.isAccessibilitySize {
            Text(title).fixedSize(horizontal: false, vertical: true)
        } else {
            Label(title, systemImage: symbol)
        }
    }

    // MARK: Sections

    private var householdControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            // The two choices that matter most, as one sentence you can tap: "5 dinners for 2 people".
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 8) { headline(inline: true) }
                VStack(alignment: .leading, spacing: 4) { headline(inline: false) }
            }
            .accessibilityElement(children: .contain)
            if let planNote {
                Label(planNote, systemImage: "heart")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(Color.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { mastheadButtons }
                VStack(alignment: .leading, spacing: 8) { mastheadButtons }
            }
        }
    }

    @ViewBuilder private func headline(inline: Bool) -> some View {
        Menu {
            Picker("Dinners this week", selection: Binding(get: { week.slots.count }, set: changeDinners)) {
                ForEach(1...max(1, min(DinnerLimits.maxDinners, SundayPilot.catalog.recipes.filter { !week.skippedRecipes.contains($0.id) }.count)), id: \.self) { n in
                    Text("\(n) \(n == 1 ? "dinner" : "dinners")").tag(n)
                }
            }
        } label: {
            choice("\(week.slots.count) \(week.slots.count == 1 ? "dinner" : "dinners")")
        }
        .disabled(!canEditDinners)
        .accessibilityLabel("Dinners this week, \(week.slots.count)")
        .accessibilityHint("Choose how many dinners to plan")
        if inline {
            Text("for").font(.numeral(.title2)).foregroundStyle(Color.inkSecondary).accessibilityHidden(true)
        }
        Menu {
            Picker("People eating", selection: Binding(get: { week.people }, set: changePeople)) {
                ForEach(1...DinnerLimits.maxPeople, id: \.self) { n in
                    Text(n == 1 ? "Just me" : "\(n) people").tag(n)
                }
            }
        } label: {
            choice(week.people == 1 ? "1 person" : "\(week.people) people")
        }
        .disabled(!canEditDinners)
        .accessibilityLabel("People eating, \(week.people)")
        .accessibilityHint("Choose how many people the dinners are for")
    }

    /// A tappable word in the headline: big, underlined, with a small arrow.
    private func choice(_ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(text).font(.numeral(.title2)).foregroundStyle(Color.ink)
                .underline(true, pattern: .dash, color: Color.inputEdge)
            Image(systemName: "chevron.down").font(.subheadline.weight(.bold)).foregroundStyle(Color.action)
        }
        .fixedSize()
        .contentShape(Rectangle())
        .frame(minHeight: 44)
    }

    /// The household picked the week themselves. Undoable like any other change to the dinners.
    private func chooseDinners(_ ids: [String]) {
        guard canEditDinners else { return }
        guard ids != week.slots else {
            if week.dinnersConfirmed != true { var updated = week; updated.dinnersConfirmed = true; save(updated) }
            return
        }
        var updated = week
        do { try updated.choose(ids) } catch { self.error = error.localizedDescription; return }
        save(updated)
        let additions = ids.filter { !week.slots.contains($0) }
        let addedName = additions.count == 1 ? SundayPilot.catalog.recipes.first { $0.id == additions[0] }?.name : nil
        let message: String
        if let addedName, ids.count == week.slots.count + 1 { message = "Added \(addedName)" }
        else if let addedName, ids.count == week.slots.count { message = "Swapped in \(addedName)" }
        else { message = "Chose \(ids.count) \(ids.count == 1 ? "dinner" : "dinners")" }
        showUndo(UndoNote(before: week, after: updated.slots, message: message), announcement: message + ".")
    }

    /// Same dinners, new amounts: the list and costs rescale to the household.
    private func changePeople(_ n: Int) {
        guard canEditDinners, n != week.people else { return }
        var updated = week
        updated.people = n
        save(updated)
        UIAccessibility.post(notification: .announcement, argument: "Dinners for \(n == 1 ? "1 person" : "\(n) people").")
    }

    /// Fewer dinners keeps the first ones; more dinners keeps these and adds new ones. Undoable.
    private func changeDinners(_ n: Int) {
        let count = week.slots.count
        guard canEditDinners, n != count else { return }
        do {
            let slots = try DinnerDiscovery.adjustedSlots(count: n, week: week)
            chooseDinners(slots)
        } catch { self.error = error.localizedDescription }
    }

    /// The household's own choices, made visible: favorites planned and dinners they never want.
    private var planNote: String? {
        let favorites = week.favoritesPlanned
        let skipped = week.skippedRecipes.count
        var parts: [String] = []
        if favorites > 0 { parts.append("Planned around your \(favorites) \(favorites == 1 ? "favorite" : "favorites")") }
        if skipped > 0 { parts.append("skipping \(skipped) \(skipped == 1 ? "dinner" : "dinners") you don’t want") }
        guard !parts.isEmpty else { return nil }
        let line = parts.joined(separator: ", ")
        return line.prefix(1).uppercased() + line.dropFirst()
    }

    /// At most one weekly moment shows: a skipped week, a week just planned, the end of a week,
    /// or a once-a-year fresh start.
    @ViewBuilder private var rhythmMoment: some View {
        let now = KitchenClock.now
        let step = currentStep
        if rhythm.isSkipping(at: now), let until = rhythm.skippedUntil {
            SkippingBanner(until: until, planNow: startNextWeek)
        } else if step == .done || week.isWrappingUp(at: now) {
            WeekWrapCard(week: week, rhythm: rhythm, startNextWeek: startNextWeek, repeatDinners: repeatDinners, skipNextWeek: skipAWeek)
        } else {
            weekAction(step)
            if step == .plan, let landmark = FreshStart.landmark(on: now), !rhythm.freshStartsSeen.contains(landmark.key) {
                FreshStartCard(title: landmark.title,
                               update: { markSeen(landmark.key); editing = SetupRequest(draft: week, startWithFoods: false) },
                               dismiss: { markSeen(landmark.key) })
            }
        }
    }

    // MARK: The next action

    /// Packages in the cart and on the list, the same count Shop shows.
    private var shopProgress: (done: Int, total: Int) {
        guard let basket = (try? week.groceryMenu())?.basket else { return (0, 0) }
        let key = SundayShoppingRecord.key(weekID: week.id, basket: basket)
        let record = SundayShoppingRecord.read(shoppingData, for: key)
        let lines = basket.purchaseLines
        return (lines.filter { record.checked.contains($0.id) }.reduce(0) { $0 + $1.packages },
                lines.reduce(0) { $0 + $1.packages })
    }

    private var currentStep: WeekStep {
        let progress = shopProgress
        let shopped = week.pickup != nil || progress.total == 0 || progress.done == progress.total
        return week.currentStep(shopped: shopped)
    }

    private func weekAction(_ step: WeekStep) -> some View {
        let progress = shopProgress
        let nextID = week.slots.first { week.cooked?.contains($0) != true }
        let nextName = nextID.flatMap { week.recipe(for: $0)?.name }
        let actionTitle: String
        let symbol: String
        let action: () -> Void
        switch step {
        case .plan:
            actionTitle = progress.total == 0 ? "Use this week · Cook" : "Use this week · Shop"
            symbol = "checkmark"
            action = confirmAndShop
        case .shop:
            actionTitle = "Shop for groceries"
            symbol = "basket.fill"
            action = openShop
        case .cook, .done:
            actionTitle = nextName.map { "Cook \($0)" } ?? "Start cooking"
            symbol = "frying.pan"
            action = { if let nextID { openCook(nextID) } }
        }
        let nextAction = Button(action: action) { Label(actionTitle, systemImage: symbol) }
            .buttonStyle(KitchenPrimaryStyle())
        return VStack(alignment: .leading, spacing: 8) {
            if typeSize.isAccessibilitySize { nextAction }
            VStack(alignment: .leading, spacing: 3) {
                Text(shoppingEstimate.map { cents in
                    week.pickup == nil ? "\(formatCents(cents)) for the week · example prices" :
                        "Original list: \(formatCents(cents)) · example prices"
                } ?? "Week cost unavailable")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.ink)
                Text(budgetLine).font(.footnote).foregroundStyle(Color.inkSecondary)
            }
            .accessibilityElement(children: .combine)
            if let basket = (try? week.groceryMenu())?.basket,
               let recorded = PriceMemory.decode(recordedPrices).estimate(for: basket.purchaseLines, storeID: PriceMemory.pilotStoreID) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(recorded.isComplete
                         ? "\(formatCents(recorded.cents)) from recorded prices"
                         : "\(formatCents(recorded.cents)) for \(recorded.matchedLines) of \(recorded.totalLines) groceries")
                        .font(.subheadline.weight(.semibold))
                    Text(PriceMemory.pilotStoreName + " · oldest price " + recorded.oldestDate.formatted(date: .abbreviated, time: .omitted))
                        .font(.footnote).foregroundStyle(Color.inkSecondary)
                }
                .accessibilityElement(children: .combine)
            }
            if !typeSize.isAccessibilitySize { nextAction }
            if step == .plan && !week.suggestions.isEmpty {
                Button { pantryRequest = PlanPantryRequest(search: "") } label: {
                    Label("Check last week’s leftovers", systemImage: "cabinet")
                }
                .buttonStyle(ChipStyle())
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.surface, in: RoundedRectangle(cornerRadius: 18))
    }

    /// Looking over the dinners is step 1; moving on to shop finishes it.
    private func confirmAndShop() {
        var updated = week
        if updated.dinnersConfirmed != true {
            updated.dinnersConfirmed = true
            save(updated)
        }
        if rhythm.readyWeekID == week.id { var r = rhythm; r.readyWeekID = nil; updateRhythm(r) }
        if shopProgress.total == 0, let first = week.slots.first(where: { week.cooked?.contains($0) != true }) { openCook(first) } else { openShop() }
    }

    private func markSeen(_ key: String) {
        var r = rhythm
        r.freshStartsSeen.insert(key)
        updateRhythm(r)
    }

    @ViewBuilder private var mastheadButtons: some View {
        Button { editing = SetupRequest(draft: week, startWithFoods: false) } label: {
            mastheadLabel("Household", symbol: "person.2")
        }
        .buttonStyle(ChipStyle())
        .accessibilityHint("People, dinners, budget, shopping day, food you like and food at home")
        Button(action: openLibrary) {
            mastheadLabel("Help and more", symbol: "questionmark.circle")
        }
        .buttonStyle(ChipStyle())
        .accessibilityHint("How Easy Dinners works, your weeks, backups and the detailed planner")
    }

    @ViewBuilder private var secondaryActions: some View {
        if !week.repeatableDinners.isEmpty && !week.isWrappingUp(at: KitchenClock.now) {
            Button("Pick dinners to repeat next week", systemImage: "arrow.clockwise", action: repeatDinners)
                .buttonStyle(ChipStyle())
        }
        if canEditDinners {
            if (week.cooked ?? []).isEmpty {
                Button { discovery = DiscoveryRequest(text: "Plan a different week") } label: {
                    Label("Suggest a different week", systemImage: "shuffle")
                }
                .buttonStyle(ChipStyle())
            }
        }
        ShareLink(item: weekShareText(week)) {
            Label("Share this week", systemImage: "square.and.arrow.up")
        }
        .buttonStyle(ChipStyle())
    }

    private var shoppingEstimate: Int? {
        if week.pickup != nil { return (try? week.groceryMenu())?.basket.totals.subtotalCents }
        return menu?.basket.totals.subtotalCents
    }

    private var budgetLine: String {
        let budget = formatCents(week.budgetCents) + " budget"
        guard let subtotal = shoppingEstimate else { return budget + " · some prices are missing" }
        let difference = week.budgetCents - subtotal
        if difference == 0 { return "Right at your " + budget }
        return formatCents(abs(difference)) + (difference > 0 ? " under your " : " over your ") + budget
    }

    @ViewBuilder private var undoToast: some View {
        if let undo, undo.before.id == week.id, undo.after == week.slots, week.pickup == nil {
            HStack(spacing: 12) {
                Text(undo.message).font(.subheadline.weight(.semibold)).foregroundStyle(Color.canvas)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Button("Undo") { restore(undo) }
                .font(.subheadline.weight(.bold)).foregroundStyle(Color.canvas).underline()
                .frame(minWidth: 56, minHeight: 44)
            }
            .padding(.horizontal, 16).padding(.vertical, 6)
            .background(Color.ink, in: Capsule())
            .offset(y: max(0, undoDrag))
            .opacity(1 - min(max(undoDrag, 0) / 160, 0.6))
            // Touching pauses the timer; a downward swipe dismisses. The Undo button keeps its own tap.
            .simultaneousGesture(DragGesture(minimumDistance: 0)
                .onChanged { value in undoHeld = true; undoDrag = value.translation.height }
                .onEnded { value in
                    undoHeld = false
                    if value.translation.height > 40 { hideUndo() }
                    withAnimation(reduceMotion ? nil : .snappy) { undoDrag = 0 }
                })
            .accessibilityElement(children: .contain)
            .accessibilityAction(named: "Dismiss") { hideUndo() }
            .padding(.horizontal, 18).padding(.bottom, 10)
            .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            // Hides after 8 seconds untouched. With VoiceOver on it stays until the next change,
            // so nobody loses Undo while still finding it.
            .task(id: "\(undo.id)-\(undoHeld)-\(voiceOver)") {
                guard !undoHeld, !voiceOver else { return }
                try? await Task.sleep(for: .seconds(8))
                if !Task.isCancelled { hideUndo() }
            }
        }
    }

    private func hideUndo() {
        withAnimation(reduceMotion ? nil : .snappy) { undo = nil }
        undoHeld = false
    }

    private func restore(_ note: UndoNote) {
        guard week.id == note.before.id, week.slots == note.after, week.pickup == nil else { return }
        var restored = week
        restored.slots = note.before.slots
        restored.dinnerDays = note.before.dinnerDays
        restored.dinners = note.before.dinners
        restored.keptRecipeIDs = note.before.keptRecipeIDs
        restored.cooked = note.before.cooked
        restored.dinnersConfirmed = note.before.dinnersConfirmed
        hideUndo()
        save(restored)
        UIAccessibility.post(notification: .announcement, argument: "Undone. Your dinners are back.")
    }

    private func showUndo(_ note: UndoNote, announcement: String) {
        undoDrag = 0
        withAnimation(reduceMotion ? nil : .snappy) { undo = note }
        UIAccessibility.post(notification: .announcement, argument: announcement + " Undo is at the bottom of the screen.")
    }

    // MARK: Actions

    #if DEBUG
    private func generateDinners() {
        do { chooseDinners(try DinnerDiscovery.suggestedWeek(for: DinnerRequest("Plan a different week"), week: week).slots) }
        catch { self.error = error.localizedDescription }
    }
    #endif

    /// Weeks saved under the old Keep step, or planned with nothing kept, now include every dinner.
    private func includeEveryDinner() {
        guard week.keptRecipeIDs != nil else { return }
        var updated = week
        updated.keptRecipeIDs = nil
        save(updated)
    }

}

/// One dinner as a row: its picture, which night it is, its name and what it uses, and Swap.
/// Tapping the row opens the cooking steps.
private struct DinnerTile: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let number: Int
    let recipe: Recipe
    let day: ShopWeekday?
    let favorite: Bool
    let cooked: Bool
    /// The first dinner not yet cooked, which Cook opens to.
    var nextUp = false
    let canSwap: Bool
    let swap: () -> Void
    let cook: () -> Void

    var body: some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
                                                  : AnyLayout(HStackLayout(alignment: .center, spacing: 14))
        layout {
            Button(action: cook) {
                HStack(alignment: .center, spacing: 14) {
                    DinnerPictureTile(recipeID: recipe.id, size: typeSize.isAccessibilitySize ? 56 : 64, cooked: cooked)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(rowLabel).font(.caption.weight(.bold)).foregroundStyle(nextUp ? Color.ink : Color.inkSecondary)
                        HStack(alignment: .firstTextBaseline, spacing: 5) {
                            Text(recipe.name).font(.system(.headline, design: .rounded, weight: .bold)).foregroundStyle(Color.ink)
                                .fixedSize(horizontal: false, vertical: true)
                            if favorite {
                                Image(systemName: "heart.fill").font(.footnote).foregroundStyle(Color.action)
                                    .accessibilityLabel("Favorite")
                            }
                        }
                        Text(sundayUsesLine(recipe)).font(.subheadline).foregroundStyle(Color.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityHint("Opens ingredients and cooking steps")
            if canSwap {
                Button(action: swap) {
                    VStack(spacing: 2) {
                        Image(systemName: "arrow.left.arrow.right").font(.body.weight(.semibold))
                        Text("Swap").font(.caption.weight(.bold))
                    }
                    .foregroundStyle(Color.action)
                    .frame(minWidth: 52, minHeight: 52)
                    .background(Color.canvas, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.hairline, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Swap \(recipe.name)")
            }
        }
        .padding(12)
        .background(Color.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(nextUp ? Color.ink : Color.clear, lineWidth: 2))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(day?.title ?? "Dinner \(number)"), \(recipe.name)\(cooked ? ", cooked" : "")\(nextUp ? ", next up" : "")")
    }

    private var rowLabel: String {
        let label = day?.title ?? "Dinner \(number)"
        if cooked { return "\(label) · Cooked" }
        if nextUp { return "\(label) · Next up" }
        return label
    }
}

/// Carries the setup sheet's starting page with the draft, so the sheet never reads an older value.
/// A nil draft means "the current week".
private struct SetupRequest: Identifiable {
    let id = UUID()
    let draft: SundayWeek?
    let startWithFoods: Bool
    var openPantry = false
}

private struct PlanPantryRequest: Identifiable {
    let id = UUID()
    let search: String
}

private struct PlanPantrySheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var draft: SundayWeek
    let search: String
    let save: ([String: Int]) -> Void

    init(week: SundayWeek, search: String, save: @escaping ([String: Int]) -> Void) {
        _draft = State(initialValue: week)
        self.search = search
        self.save = save
    }

    var body: some View {
        NavigationStack {
            SundayPantryEditor(draft: $draft, initialSearch: search, onSave: { save($0.pantry) })
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
        .presentedTint()
    }
}

private struct DiscoveryRequest: Identifiable {
    let id = UUID()
    var target: DinnerDiscovery.Target = .add
    var text = ""
}

private struct UndoNote {
    let id = UUID()
    let before: SundayWeek
    let after: [String]
    let message: String
}

/// Food already at home for this week. Confirmed amounts are subtracted once before packages are counted.
/// Things sold by weight or volume are chosen as a share of their store package ("½ of the 2 lb bag"),
/// with the kitchen amount beside it; things counted one by one are typed as a number. No grams.
struct SundayPantryEditor: View {
    @Binding var draft: SundayWeek
    var initialSearch = ""
    var onSave: ((SundayWeek) -> Void)? = nil
    @State private var search = ""
    @State private var counts: [String: String] = [:]
    @State private var shares: [String: Int] = [:]
    @State private var error: String?
    @Environment(\.dismiss) private var dismiss
    private static let staples = ["eggs", "rice", "oil", "onion", "tortillas"]

    private func isCounted(_ item: Ingredient) -> Bool { item.unit == .count }

    var body: some View {
        Form {
            if !draft.suggestions.isEmpty && search.isEmpty {
                Section("Possible leftovers from last week") {
                    ForEach(SundayPilot.catalog.ingredients.filter { draft.suggestions[$0.id] != nil }) { item in
                        if let suggested = draft.suggestions[item.id] {
                            let amount = qtyText(suggested, item.unit, ingredientID: item.id)
                            let confirmed = isCounted(item) ? Int(counts[item.id] ?? "") == suggested : shares[item.id] == suggested
                            Button(confirmed ? "Added \(amount) of \(item.name.lowercased())" : "I still have \(amount) of \(item.name.lowercased())") {
                                if isCounted(item) { counts[item.id] = String(suggested) } else { shares[item.id] = suggested }
                            }
                            .frame(minHeight: 44)
                            .disabled(confirmed)
                        }
                    }
                }
            }
            if search.isEmpty {
                Section("Common staples") {
                    ForEach(Self.staples.compactMap { id in SundayPilot.catalog.ingredients.first { $0.id == id } }) { item in
                        if isCounted(item) { countRow(item) } else { shareRow(item) }
                    }
                }
            }
            ForEach(StoreAisle.allCases) { aisle in
                let items = SundayPilot.catalog.ingredients.filter { item in
                    StoreAisle.of(item.id) == aisle && (search.isEmpty ? !Self.staples.contains(item.id) : item.name.localizedCaseInsensitiveContains(search))
                }
                if !items.isEmpty {
                    Section(aisle.title) {
                        ForEach(items) { item in
                            if isCounted(item) { countRow(item) } else { shareRow(item) }
                        }
                    }
                }
            }
            if let error { Text(error).foregroundStyle(Color.danger) }
        }
        .screenBackground()
        .searchable(text: $search, prompt: "Search food at home")
        .scrollDismissesKeyboard(.interactively)
        .onAppear {
            search = initialSearch
            for item in SundayPilot.catalog.ingredients {
                guard let amount = draft.pantry[item.id] else { continue }
                if isCounted(item) { counts[item.id] = String(amount) } else { shares[item.id] = amount }
            }
        }
        .navigationTitle("Food at home").navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    do {
                        var amounts: [String: Int] = [:]
                        for item in SundayPilot.catalog.ingredients {
                            if isCounted(item) {
                                guard let raw = counts[item.id], !raw.isEmpty else { continue }
                                let n = try parseWholeQuantity(raw, field: item.name)
                                if n > 0 { amounts[item.id] = n }
                            } else if let n = shares[item.id], n > 0 {
                                amounts[item.id] = n
                            }
                        }
                        draft.pantry = amounts
                        onSave?(draft)
                        dismiss()
                    } catch { self.error = error.localizedDescription }
                }
            }
        }
    }

    private func countRow(_ item: Ingredient) -> some View {
        HStack {
            Text(item.name)
            Spacer()
            TextField("0", text: Binding(get: { counts[item.id] ?? "" }, set: { counts[item.id] = $0 }))
                .multilineTextAlignment(.trailing).keyboardType(.numberPad).frame(width: 66)
                .accessibilityLabel("\(item.name), how many")
            Text(quantityUnitLabel(item.unit, ingredientID: item.id, count: 2) == "ct" ? "" : quantityUnitLabel(item.unit, ingredientID: item.id, count: 2))
                .foregroundStyle(Color.inkSecondary)
        }
        .frame(minHeight: 44)
    }

    /// None, ¼, ½, ¾, 1, 1½ or 2 packages, plus an amount recorded earlier that isn't one of those.
    private func shareRow(_ item: Ingredient) -> some View {
        let package = item.product.packageQty
        var options = [0] + [1, 2, 3, 4, 6, 8].map { max(1, $0 * package / 4) }
        if let current = shares[item.id], !options.contains(current) { options.append(current); options.sort() }
        return Picker(selection: Binding(get: { shares[item.id] ?? 0 }, set: { shares[item.id] = $0 })) {
            ForEach(options, id: \.self) { amount in
                Text(shareLabel(amount, item: item)).tag(amount)
            }
        } label: {
            Text(item.name)
        }
        .pickerStyle(.menu)
        .frame(minHeight: 44)
    }

    private func shareLabel(_ amount: Int, item: Ingredient) -> String {
        guard amount > 0 else { return "None" }
        let kitchen = qtyText(amount, item.unit, ingredientID: item.id)
        let package = max(item.product.packageQty, 1)
        let quarters = Int((Double(amount * 4) / Double(package)).rounded())
        guard quarters > 0, abs(quarters * package / 4 - amount) <= 1 else { return kitchen }
        return householdAmountLabel(quarters, ingredient: item) + " · " + kitchen
    }
}
