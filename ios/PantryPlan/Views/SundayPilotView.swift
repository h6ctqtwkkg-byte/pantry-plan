import SwiftUI

/// Plan mode: the week as color-blocked dinners under one cost block, with Generate on top.
struct PlanScreen: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .largeTitle) private var totalSize: CGFloat = 54
    let week: SundayWeek
    let save: (SundayWeek) -> Void
    let openLibrary: () -> Void
    let openShop: () -> Void
    let openCook: (String) -> Void
    let rhythm: KitchenRhythm
    let updateRhythm: (KitchenRhythm) -> Void
    let startNextWeek: () -> Void
    let skipAWeek: () -> Void
    @State private var editing: SetupRequest? = KitchenLaunch.value("ppSheet") == "household" ? SetupRequest(draft: nil, startWithFoods: false) : nil
    @State private var swap: DinnerSwapSheet?
    @State private var findingDinner = KitchenLaunch.value("ppSheet") == "ideas"
    @State private var choosing = KitchenLaunch.value("ppSheet") == "choose"
    @State private var error: String?
    @State private var undo: UndoNote?
    /// True while a finger is on the undo bar, which pauses its timer.
    @State private var undoHeld = false
    @State private var undoDrag: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @AppStorage(PantrySnapshotBuilder.shoppingKey) private var shoppingData = Data()

    private var menu: SundayMenu? { try? week.currentMenu() }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                // Order follows the questions people bring: what do I do, what are we eating, does it fit, what next.
                masthead
                rhythmMoment
                VStack(spacing: 10) {
                    let nextUp = week.slots.first { week.cooked?.contains($0) != true }
                    ForEach(Array(week.slots.enumerated()), id: \.offset) { index, id in
                        if let recipe = SundayPilot.catalog.recipes.first(where: { $0.id == id }) {
                            DinnerTile(number: index + 1, recipe: recipe,
                                       favorite: week.favorites.contains(id),
                                       cooked: week.cooked?.contains(id) == true,
                                       nextUp: id == nextUp,
                                       swap: { if let menu { chooseSwap(index, menu: menu) } },
                                       cook: { openCook(id) })
                        }
                    }
                }
                costBlock
                shopCallout
                // Three chips rarely fit side by side, so they stack under the Shop button.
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
                    undo = nil
                    save(updated)
                    editing = nil
                }
                .navigationTitle(draft.slots.isEmpty ? "Next week" : "Your household")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { editing = nil } } }
            }
            .presentedTint()
        }
        .sheet(isPresented: $findingDinner) { DinnerIdeasSheet(week: week, save: save) }
        .sheet(isPresented: $choosing) { ChooseDinnersSheet(week: week, apply: chooseDinners) }
        .sheet(item: $swap) { selection in
            SwapSheet(selection: selection, favorites: week.favorites,
                      toggleFavorite: { toggleFavorite(selection.currentID) },
                      choose: { option in apply(option, replacing: selection.replacing); swap = nil },
                      cancel: { swap = nil })
                .presentationDetents([.medium, .large])
                .presentedTint()
        }
        .alert("Couldn’t update dinners", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("OK") { error = nil }
        } message: { Text(error ?? "") }
        .task {
            #if DEBUG
            if KitchenLaunch.value("ppSheet") == "swap", let menu, !menu.slots.isEmpty { chooseSwap(min(2, menu.slots.count - 1), menu: menu) }
            // Test hooks call the same actions the buttons call.
            switch KitchenLaunch.value("ppAction") {
            case "generate": generateDinners()
            case "swap":
                if let menu, let option = try? SundayPilot.swaps(for: 2, menu: menu, people: week.people, budgetCents: week.budgetCents,
                                                                 pantry: week.pantry, excluded: week.skippedRecipes).first {
                    apply(option, replacing: menu.basket.meals[2].name)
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

    // MARK: Sections

    private var masthead: some View {
        VStack(alignment: .leading, spacing: 10) {
            Kicker("This week")
            // The two choices that matter most, as one sentence you can tap: "5 dinners for 2 people".
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 8) { headline }
                VStack(alignment: .leading, spacing: 4) { headline }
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

    @ViewBuilder private var headline: some View {
        Menu {
            Picker("Dinners this week", selection: Binding(get: { week.slots.count }, set: changeDinners)) {
                ForEach(1...min(DinnerLimits.maxDinners, SundayPilot.catalog.recipes.count - week.skippedRecipes.count), id: \.self) { n in
                    Text("\(n) \(n == 1 ? "dinner" : "dinners")").tag(n)
                }
            }
        } label: {
            choice("\(week.slots.count) \(week.slots.count == 1 ? "dinner" : "dinners")")
        }
        .accessibilityLabel("Dinners this week, \(week.slots.count)")
        .accessibilityHint("Choose how many dinners to plan")
        Text("for").font(.numeral(.title2)).foregroundStyle(Color.inkSecondary).accessibilityHidden(true)
        Menu {
            Picker("People eating", selection: Binding(get: { week.people }, set: changePeople)) {
                ForEach(1...DinnerLimits.maxPeople, id: \.self) { n in
                    Text(n == 1 ? "Just me" : "\(n) people").tag(n)
                }
            }
        } label: {
            choice(week.people == 1 ? "1 person" : "\(week.people) people")
        }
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
        guard ids != week.slots else {
            if week.dinnersConfirmed != true { var updated = week; updated.dinnersConfirmed = true; save(updated) }
            return
        }
        var updated = week
        do { try updated.choose(ids) } catch { self.error = error.localizedDescription; return }
        save(updated)
        let message = "Chose \(ids.count) \(ids.count == 1 ? "dinner" : "dinners")"
        showUndo(UndoNote(weekID: week.id, before: week.slots, after: updated.slots, message: message), announcement: message + ".")
    }

    /// Same dinners, new amounts: the list and costs rescale to the household.
    private func changePeople(_ n: Int) {
        guard n != week.people else { return }
        var updated = week
        updated.people = n
        save(updated)
        UIAccessibility.post(notification: .announcement, argument: "Dinners for \(n == 1 ? "1 person" : "\(n) people").")
    }

    /// Fewer dinners keeps the first ones; more dinners keeps these and adds new ones. Undoable.
    private func changeDinners(_ n: Int) {
        let count = week.slots.count
        guard n != count else { return }
        var updated = week
        updated.dinners = n
        if n < count {
            updated.slots = Array(week.slots.prefix(n))
        } else {
            do {
                let menu = try SundayPilot.plan(people: week.people, dinners: n, budgetCents: week.budgetCents, pantry: week.pantry,
                                                excluded: week.skippedRecipes, favorites: week.favorites, tastes: week.tastes ?? [],
                                                requested: Set(week.slots), recent: Set(week.recentRecipes ?? []))
                updated.slots = week.slots + menu.slots.filter { !week.slots.contains($0) }
            } catch {
                self.error = error.localizedDescription
                return
            }
        }
        updated.keptRecipeIDs = nil
        save(updated)
        let message = n > count ? "Added \(n - count) \(n - count == 1 ? "dinner" : "dinners")" : "Now \(n) \(n == 1 ? "dinner" : "dinners")"
        showUndo(UndoNote(weekID: week.id, before: week.slots, after: updated.slots, message: message), announcement: message + ".")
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
            WeekWrapCard(week: week, rhythm: rhythm, startNextWeek: startNextWeek, skipNextWeek: skipAWeek)
        } else {
            stepsCard(step)
            if step == .plan, let landmark = FreshStart.landmark(on: now), !rhythm.freshStartsSeen.contains(landmark.key) {
                FreshStartCard(title: landmark.title,
                               update: { markSeen(landmark.key); editing = SetupRequest(draft: week, startWithFoods: false) },
                               dismiss: { markSeen(landmark.key) })
            }
        }
    }

    // MARK: The three steps

    /// Packages in the cart and on the list, the same count Shop shows.
    private var shopProgress: (done: Int, total: Int) {
        guard let basket = (try? week.groceryMenu())?.basket else { return (0, 0) }
        let key = SundayShoppingRecord.key(weekID: week.id, basket: basket)
        let record = (try? JSONDecoder().decode(SundayShoppingRecord.self, from: shoppingData)).flatMap { $0.listKey == key ? $0 : nil }
        let lines = basket.purchaseLines
        return (lines.filter { record?.checked.contains($0.id) == true }.reduce(0) { $0 + $1.packages },
                lines.reduce(0) { $0 + $1.packages })
    }

    private var currentStep: WeekStep {
        let progress = shopProgress
        let shopped = progress.total == 0 || progress.done == progress.total || rhythm.shoppedWeeks?.contains(week.id) == true
        return week.currentStep(shopped: shopped)
    }

    @ViewBuilder private func stepsCard(_ step: WeekStep) -> some View {
        let progress = shopProgress
        let wrap = week.wrap
        let nextID = week.slots.first { week.cooked?.contains($0) != true }
        let nextName = nextID.flatMap { id in SundayPilot.catalog.recipes.first { $0.id == id }?.name } ?? "your next dinner"
        let shopDetail = progress.total == 0 ? "Nothing to buy" : (step > .shop ? "Done" : "\(progress.done) of \(progress.total)")
        let cookDetail = "\(wrap.cooked) of \(wrap.dinners)"
        switch step {
        case .plan:
            WeekStepsCard(step: step, shopDetail: shopDetail, cookDetail: cookDetail,
                          instruction: "Here are \(week.slots.count) dinners for this week. Swap any you don’t want, or choose your own.",
                          actionTitle: progress.total == 0 ? "These look good · start cooking" : "These look good · shop for \(progress.total) items",
                          actionSymbol: "checkmark", action: confirmAndShop,
                          extra: AnyView(VStack(alignment: .leading, spacing: 8) {
                              Button { choosing = true } label: { Label("Choose my own dinners", systemImage: "checklist") }
                                  .buttonStyle(ChipStyle())
                              if !week.suggestions.isEmpty && week.pantry.isEmpty {
                                  Button { editing = SetupRequest(draft: week, startWithFoods: false, openPantry: true) } label: {
                                      Label("Leftovers from last week?", systemImage: "cabinet")
                                  }.buttonStyle(ChipStyle())
                              }
                          }))
        case .shop:
            WeekStepsCard(step: step, shopDetail: shopDetail, cookDetail: cookDetail,
                          instruction: "Tick things off as they go in your cart in the store, or add them all to your Walmart cart.",
                          actionTitle: "Go shopping · \(progress.done) of \(progress.total) in your cart", actionSymbol: "basket.fill",
                          action: openShop)
        case .cook, .done:
            WeekStepsCard(step: step, shopDetail: shopDetail, cookDetail: cookDetail,
                          instruction: "Next up: \(nextName). Cook shows one step at a time in big letters.",
                          actionTitle: "Cook \(nextName)", actionSymbol: "frying.pan",
                          action: { if let nextID { openCook(nextID) } })
        }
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
            Label("Household", systemImage: "person.2")
        }
        .buttonStyle(ChipStyle())
        .accessibilityHint("People, dinners, budget, shopping day, food you like and food at home")
        Button(action: openLibrary) {
            Label("Help and more", systemImage: "questionmark.circle")
        }
        .buttonStyle(ChipStyle())
        .accessibilityHint("How Pantry Plan works, your weeks, backups and the detailed planner")
    }

    /// Less-used actions sit below the week: a fresh set of dinners (undoable) and sharing.
    @ViewBuilder private var secondaryActions: some View {
        Button { choosing = true } label: {
            Label("Choose dinners yourself", systemImage: "checklist")
        }
        .buttonStyle(ChipStyle())
        .accessibilityHint("Browse every dinner and pick the ones you want this week")
        Button { findingDinner = true } label: {
            Label("Find a dinner with AI", systemImage: "sparkles")
        }
        .buttonStyle(ChipStyle())
        .accessibilityHint("Describe what sounds good and get dinner ideas made from groceries Pantry Plan can price")
        Button(action: generateDinners) {
            Label("Pick \(SundayWeek.defaultDinnerCount) different dinners", systemImage: "shuffle")
        }
        .buttonStyle(ChipStyle())
        .accessibilityHint("Replaces this week’s dinners with ones you haven’t had lately. You can undo it.")
        ShareLink(item: weekShareText(week)) {
            Label("Share this week", systemImage: "square.and.arrow.up")
        }
        .buttonStyle(ChipStyle())
        .accessibilityHint("Sends the dinners and what to buy as text, for example to your partner")
    }

    /// One compact card: the estimate, the budget answer in words, and a bar. The dinners come right after.
    private var costBlock: some View {
        let subtotal = menu?.basket.totals.subtotalCents
        return VStack(alignment: .leading, spacing: 8) {
            Kicker("Estimated cost", color: Color.ink)
            Text(subtotal.map(formatCents) ?? "Incomplete")
                .font(.system(size: min(totalSize * 0.8, 48), weight: .black, design: .rounded))
                .minimumScaleFactor(0.6).lineLimit(1)
                .monospacedDigit()
                .contentTransition(.numericText(value: Double(subtotal ?? 0)))
                .foregroundStyle(Color.ink)
            if let subtotal {
                MeterBar(fraction: week.budgetCents > 0 ? Double(subtotal) / Double(week.budgetCents) : 1,
                         tint: Color.highlightMeter, track: Color.highlightTrack)
            }
            Label(budgetLine, systemImage: (subtotal ?? 0) > week.budgetCents ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                .font(.subheadline.weight(.semibold)).foregroundStyle(Color.ink)
            Text("Example prices, before tax and fees. Walmart sets the real price.")
                .font(.footnote).foregroundStyle(Color.inkSecondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.highlight, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        // The total and meter roll to their new values after a swap or new menu; instant with Reduce Motion.
        .animation(reduceMotion ? nil : .snappy(duration: 0.45), value: subtotal)
        .accessibilityElement(children: .combine)
    }

    private var budgetLine: String {
        let budget = formatCents(week.budgetCents) + " budget"
        guard let subtotal = menu?.basket.totals.subtotalCents else { return budget + " · some prices are missing" }
        let difference = week.budgetCents - subtotal
        if difference == 0 { return "Right at your " + budget }
        return formatCents(abs(difference)) + (difference > 0 ? " under your " : " over your ") + budget
    }

    /// The next step is the one filled button on Plan.
    private var shopCallout: some View {
        let packs = (try? week.groceryMenu())?.basket.purchaseLines.reduce(0) { $0 + $1.packages } ?? 0
        return VStack(alignment: .leading, spacing: 6) {
            Button(action: confirmAndShop) {
                Label(packs == 0 ? "Nothing to buy · start cooking" : "Shop for \(packs) \(packs == 1 ? "item" : "items")",
                      systemImage: packs == 0 ? "frying.pan" : "basket.fill")
            }
            .buttonStyle(KitchenPrimaryStyle())
            if packs > 0 {
                Text("In the store, or added to your Walmart cart")
                    .font(.footnote).foregroundStyle(Color.inkSecondary)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    @ViewBuilder private var undoToast: some View {
        if let undo, undo.weekID == week.id, undo.after == week.slots {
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
        var restored = week
        restored.slots = note.before
        restored.dinners = note.before.count
        restored.keptRecipeIDs = nil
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

    private func generateDinners() {
        var updated = week
        updated.dinners = SundayWeek.defaultDinnerCount
        // New dinners means different dinners: rotate away from the ones on screen and recent ones.
        var recent = week.slots
        for id in week.recentRecipes ?? [] where !recent.contains(id) { recent.append(id) }
        let spare = SundayPilot.catalog.recipes.count - week.skippedRecipes.count - updated.dinners
        updated.recentRecipes = Array(recent.prefix(max(spare, 0)))
        do {
            try updated.generate()
            updated.keptRecipeIDs = nil
            updated.cooked = nil
            save(updated)
            showUndo(UndoNote(weekID: week.id, before: week.slots, after: updated.slots, message: "New \(updated.slots.count)-dinner menu"),
                     announcement: "Your \(updated.slots.count)-dinner menu is ready.")
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func apply(_ swap: SundaySwap, replacing: String) {
        var changed = week
        changed.applySwap(swap.menu.slots)
        changed.keptRecipeIDs = nil
        save(changed)
        showUndo(UndoNote(weekID: week.id, before: week.slots, after: changed.slots, message: "Swapped \(replacing.lowercased())"),
                 announcement: "Swapped \(replacing.lowercased()).")
    }

    private func toggleFavorite(_ id: String) {
        var updated = week
        if updated.favorites.contains(id) { updated.favorites.remove(id) } else { updated.favorites.insert(id) }
        save(updated)
    }

    /// Weeks saved under the old Keep step, or planned with nothing kept, now include every dinner.
    private func includeEveryDinner() {
        guard week.keptRecipeIDs != nil else { return }
        var updated = week
        updated.keptRecipeIDs = nil
        save(updated)
    }

    private func chooseSwap(_ index: Int, menu: SundayMenu) {
        do {
            let options = try SundayPilot.swaps(for: index, menu: menu, people: week.people,
                                                budgetCents: week.budgetCents, pantry: week.pantry, excluded: week.skippedRecipes)
            let favorites = week.favorites
            let ordered = options.filter { favorites.contains($0.recipe.id) } + options.filter { !favorites.contains($0.recipe.id) }
            swap = DinnerSwapSheet(currentID: menu.slots[index], number: index + 1,
                                   replacing: menu.basket.meals[index].name, options: ordered)
        } catch { self.error = error.localizedDescription }
    }
}

/// One dinner as a row: its picture, which night it is, its name and what it uses, and Swap.
/// Tapping the row opens the cooking steps.
private struct DinnerTile: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let number: Int
    let recipe: Recipe
    let favorite: Bool
    let cooked: Bool
    /// The first dinner not yet cooked, which Cook opens to.
    var nextUp = false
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
        .padding(12)
        .background(Color.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(nextUp ? Color.ink : Color.clear, lineWidth: 2))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Dinner \(number), \(recipe.name)\(cooked ? ", cooked" : "")\(nextUp ? ", next up" : "")")
    }

    private var rowLabel: String {
        if cooked { return "Dinner \(number) · Cooked" }
        if nextUp { return "Dinner \(number) · Next up" }
        return "Dinner \(number)"
    }
}

/// Swap one dinner: favorites first, each option with what it uses and the sample price change.
private struct SwapSheet: View {
    let selection: DinnerSwapSheet
    let favorites: Set<String>
    let toggleFavorite: () -> Void
    let choose: (SundaySwap) -> Void
    let cancel: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        Kicker("Dinner \(selection.number)")
                        Text("Instead of \(selection.replacing.lowercased())")
                            .font(.system(.title2, design: .rounded, weight: .bold)).foregroundStyle(Color.ink)
                            .accessibilityAddTraits(.isHeader)
                        Button(action: toggleFavorite) {
                            Label(favorites.contains(selection.currentID) ? "Favorite · comes first in future weeks" : "Mark \(selection.replacing.lowercased()) as a favorite",
                                  systemImage: favorites.contains(selection.currentID) ? "heart.fill" : "heart")
                        }
                        .buttonStyle(ChipStyle())
                    }
                    if selection.options.isEmpty {
                        Text("Every dinner is already in your week. For more choices, add your own dinners in Who’s eating, or plan fewer dinners.")
                            .foregroundStyle(Color.inkSecondary)
                    } else if selection.options.count == 1 {
                        Text("The other dinners are already in your week. You can add your own in Who’s eating.")
                            .font(.footnote).foregroundStyle(Color.inkSecondary)
                    }
                    // Short headed groups are easier to scan than one long list: favorites,
                    // dinners that use up what you're already buying, then by main ingredient.
                    ForEach(groups, id: \.title) { group in
                        VStack(alignment: .leading, spacing: 8) {
                            Kicker(group.title, color: .ink)
                            ForEach(group.options) { option in
                                Button { choose(option) } label: { optionRow(option) }
                                    .buttonStyle(.plain)
                                    .accessibilityHint("Puts this dinner in your week")
                            }
                        }
                    }
                }
                .padding(18)
            }
            .scrollContentBackground(.hidden)
            .background(Color.canvas.ignoresSafeArea())
            .navigationTitle("Swap a dinner").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel", action: cancel) } }
        }
    }

    private var groups: [(title: String, options: [SundaySwap])] {
        let favorite = selection.options.filter { favorites.contains($0.recipe.id) }
        let usesUp = selection.options.filter { !favorites.contains($0.recipe.id) && !$0.usesUp.isEmpty }
        let rest = selection.options.filter { !favorites.contains($0.recipe.id) && $0.usesUp.isEmpty }
        let families: [(String, String)] = [("chicken", "Chicken"), ("ground-beef", "Beef"), ("ground-turkey", "Turkey"),
                                            ("fish", "Fish"), ("meatballs", "Meatballs"), ("sausage", "Smoked sausage"),
                                            ("bacon", "Bacon"), ("beans", "Beans"), ("eggs", "Eggs"), ("other", "More dinners")]
        var result: [(title: String, options: [SundaySwap])] = []
        if !favorite.isEmpty { result.append(("Your favorites", favorite)) }
        if !usesUp.isEmpty { result.append(("Uses up your leftovers", usesUp)) }
        for (key, title) in families {
            let matching = rest.filter { SundayPilot.traits($0.recipe).protein == key }
            if !matching.isEmpty { result.append((title, matching)) }
        }
        return result
    }

    private func optionRow(_ option: SundaySwap) -> some View {
        HStack(alignment: .top, spacing: 14) {
            DinnerPictureTile(recipeID: option.recipe.id, size: 48)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(option.recipe.name).font(.system(.headline, design: .rounded, weight: .bold)).foregroundStyle(Color.ink)
                    if favorites.contains(option.recipe.id) {
                        Label("Favorite", systemImage: "heart.fill").font(.footnote.weight(.semibold)).foregroundStyle(Color.action)
                    }
                }
                Text(sundayUsesLine(option.recipe)).font(.subheadline).foregroundStyle(Color.inkSecondary)
                if !option.usesUp.isEmpty {
                    Label("Uses up the leftover " + option.usesUp.formatted(.list(type: .and)), systemImage: "leaf")
                        .font(.footnote.weight(.semibold)).foregroundStyle(Color.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let note = priceNote(option.deltaCents) {
                    Text(note).font(.footnote.weight(.semibold)).foregroundStyle(Color.inkSecondary)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
        .background(Color.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 20))
    }

    private func priceNote(_ delta: Int?) -> String? {
        guard let delta else { return nil }
        if delta == 0 { return "Same cost (example prices)" }
        return "About \(formatCents(abs(delta))) \(delta < 0 ? "less" : "more") (example prices)"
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

private struct DinnerSwapSheet: Identifiable {
    let id = UUID()
    let currentID: String
    let number: Int
    let replacing: String
    let options: [SundaySwap]
}

private struct UndoNote {
    let id = UUID()
    let weekID: UUID
    let before: [String]
    let after: [String]
    let message: String
}

/// Food already at home for this week. Confirmed amounts are subtracted once before packages are counted.
/// Things sold by weight or volume are chosen as a share of their store package ("½ of the 2 lb bag"),
/// with the kitchen amount beside it; things counted one by one are typed as a number. No grams.
struct SundayPantryEditor: View {
    @Binding var draft: SundayWeek
    @State private var counts: [String: String] = [:]
    @State private var shares: [String: Int] = [:]
    @State private var error: String?
    @Environment(\.dismiss) private var dismiss

    private func isCounted(_ item: Ingredient) -> Bool { item.unit == .count }

    var body: some View {
        Form {
            if !draft.suggestions.isEmpty {
                Section("Possible leftovers from last week") {
                    ForEach(SundayPilot.catalog.ingredients.filter { draft.suggestions[$0.id] != nil }) { item in
                        if let suggested = draft.suggestions[item.id] {
                            let amount = qtyText(suggested, item.unit, ingredientID: item.id)
                            Button("I still have \(amount) of \(item.name.lowercased())") {
                                if isCounted(item) { counts[item.id] = String(suggested) } else { shares[item.id] = suggested }
                            }
                            .frame(minHeight: 44)
                        }
                    }
                }
            }
            ForEach(StoreAisle.allCases) { aisle in
                let items = SundayPilot.catalog.ingredients.filter { StoreAisle.of($0.id) == aisle }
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
        .scrollDismissesKeyboard(.interactively)
        .onAppear {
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
