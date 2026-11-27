import SwiftUI

/// Household: one page for who's eating, how many dinners, budget, shopping day, tastes,
/// a typed food request, food at home and dinners to skip. Saving re-plans the week.
struct SundaySetupView: View {
    @Environment(AppModel.self) private var model
    let initial: SundayWeek
    private let startWithFoods: Bool
    let onPlan: (SundayWeek) -> Void
    /// Starts next week from this one; nil when this sheet is already next week.
    let planNextWeek: (() -> Void)?
    let skipAWeek: (() -> Void)?
    @State private var draft: SundayWeek
    @State private var showPantry: Bool
    @State private var showMore = false
    /// Debug captures only: opens the new-dinner editor (ppPush=new-dinner).
    @State private var showNewDinner = KitchenLaunch.value("ppPush") == "new-dinner"
    @AppStorage("kitchen.weeklyReminder.v1") private var reminderOn = false
    @State private var remindersBlocked = false
    /// Watched so dinners added here appear in Never suggest straight away.
    @AppStorage(HouseholdDinner.storageKey) private var householdDinnersData = Data()
    @State private var budget: String
    @State private var error: String?
    @State private var foodText: String
    @State private var matching = false
    @State private var matchTask: Task<Void, Never>?
    @State private var needsFoodHelp = false
    @State private var pairing = false
    @FocusState private var editingBudget: Bool

    init(initial: SundayWeek, startWithFoods: Bool, openPantry: Bool = false, planNextWeek: (() -> Void)? = nil,
         skipAWeek: (() -> Void)? = nil, onPlan: @escaping (SundayWeek) -> Void) {
        self.initial = initial
        self.startWithFoods = startWithFoods
        self.planNextWeek = planNextWeek
        self.skipAWeek = skipAWeek
        _showPantry = State(initialValue: openPantry || KitchenLaunch.value("ppPush") == "pantry")
        self.onPlan = onPlan
        _draft = State(initialValue: initial)
        _foodText = State(initialValue: initial.foodNote?.text ?? "")
        _budget = State(initialValue: formatCents(initial.budgetCents))
    }

    var body: some View {
        let _ = householdDinnersData
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    // Plain questions with every answer visible: one tap, no counting up and down.
                    group("How many people are eating?") {
                        NumberChoices(value: $draft.people, range: 1...DinnerLimits.maxPeople) { $0 == 1 ? "Just me" : "\($0)" }
                    }
                    group("How many dinners this week?") {
                        NumberChoices(value: $draft.dinners, range: 1...min(DinnerLimits.maxDinners, SundayPilot.catalog.recipes.count)) { "\($0)" }
                    }
                    group("Dinner budget") {
                        HStack {
                            Text("$").font(.numeral(.title)).foregroundStyle(Color.inkSecondary).accessibilityHidden(true)
                            TextField("40.00", text: Binding(get: { budget.replacingOccurrences(of: "$", with: "") }, set: { budget = $0 }))
                                .font(.numeral(.title)).keyboardType(.decimalPad).focused($editingBudget)
                                .accessibilityLabel("Dinner budget in dollars")
                        }
                        .padding(.horizontal, 16).frame(minHeight: 60)
                        .background(Color.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        Text("Compared with example prices, before tax and fees.")
                            .font(.footnote).foregroundStyle(Color.inkSecondary)
                    }
                    group("Food you like") {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 8)], alignment: .leading, spacing: 8) {
                            ForEach(DinnerTaste.allCases) { taste in
                                let selected = draft.tastes?.contains(taste) == true
                                Button {
                                    var choices = draft.tastes ?? []
                                    if selected { choices.remove(taste) } else { choices.insert(taste) }
                                    draft.tastes = choices
                                } label: {
                                    Label(taste.title, systemImage: selected ? "checkmark" : "plus")
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(ChipStyle(filled: selected))
                                .accessibilityAddTraits(selected ? .isSelected : [])
                            }
                        }
                    }
                    .id("foods")
                    group("Food at home") {
                        NavigationLink { SundayPantryEditor(draft: $draft) } label: {
                            HStack {
                                Image(systemName: "cabinet").foregroundStyle(Color.action).accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(pantryTitle).font(.body.weight(.semibold)).foregroundStyle(Color.ink)
                                    Text("Subtracted once before packages are counted").font(.subheadline).foregroundStyle(Color.inkSecondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(Color.inkSecondary).accessibilityHidden(true)
                            }
                            .padding(14).frame(minHeight: 60)
                            .background(Color.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                    // Settings most people never need, one tap away.
                    Button { withAnimation(.snappy) { showMore.toggle() } } label: {
                        HStack {
                            Text("More options").font(.body.weight(.semibold)).foregroundStyle(Color.ink)
                            Text("Shopping day, reminders, your own dinners, dinners to skip")
                                .font(.footnote).foregroundStyle(Color.inkSecondary).lineLimit(1).minimumScaleFactor(0.8)
                            Spacer(minLength: 4)
                            Image(systemName: showMore ? "chevron.up" : "chevron.down").foregroundStyle(Color.action)
                        }
                        .frame(minHeight: 48).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(showMore ? .isSelected : [])
                    if showMore {
                    group("Shopping day") {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                dayChip(nil, title: "It varies")
                                ForEach(ShopWeekday.allCases) { day in dayChip(day, title: String(day.title.prefix(3))) }
                            }
                        }
                        reminderToggle
                    }
                    group("Ask for something") {
                        TextField("For example, pasta but no chicken", text: $foodText, axis: .vertical)
                            .accessibilityLabel("Foods you want or want to skip")
                            .lineLimit(1...4).padding(14).inputField()
                        if let match = currentMatch {
                            matchSummary(match)
                        } else if !noteText.isEmpty {
                            if DinnerRequest(noteText).householdMatch() != nil {
                                Text("These food preferences can be matched on this device.")
                                    .font(.footnote).foregroundStyle(Color.inkSecondary)
                            } else if DinnerRequest(noteText).allowsGeneration {
                                Text("Tap Match with Haiku to send these words and review the matches.")
                                    .font(.footnote).foregroundStyle(Color.inkSecondary)
                                Button(matching ? "Matching…" : "Match with Haiku", action: findDinners)
                                    .buttonStyle(ChipStyle()).disabled(matching)
                            } else {
                                Text("Use Find a dinner to apply this request to a meal or a week.")
                                    .font(.footnote).foregroundStyle(Color.inkSecondary)
                            }
                        }
                        if needsFoodHelp {
                            HStack {
                                Button("Connect Haiku") { pairing = true }
                                Spacer()
                            }
                            .font(.subheadline.weight(.semibold)).frame(minHeight: 44)
                        }
                    }
                    if let planNextWeek {
                        group("Next week") {
                            Button(action: planNextWeek) {
                                Label("Plan next week", systemImage: "calendar.badge.plus")
                                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            }
                            .font(.body.weight(.semibold))
                            Text("Starts next week, already planned around your favorites. You can check leftovers after.")
                                .font(.footnote).foregroundStyle(Color.inkSecondary)
                            if let skipAWeek {
                                Button(action: skipAWeek) {
                                    Label("Skip a week", systemImage: "pause.circle")
                                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                }
                                .font(.body.weight(.semibold))
                                Text("Away or eating out? No shopping and no reminder for seven days. Nothing is lost.")
                                    .font(.footnote).foregroundStyle(Color.inkSecondary)
                            }
                        }
                    }
                    group("Your dinners") {
                        YourDinnersSection(currentSlots: initial.slots, ingredientsLocked: initial.pickup != nil)
                    }
                    group("Never suggest") {
                        VStack(spacing: 0) {
                            ForEach(SundayPilot.catalog.recipes) { recipe in
                                Toggle(isOn: Binding(get: { draft.excluded.contains(recipe.id) }, set: {
                                    if $0 { draft.excluded.insert(recipe.id) } else { draft.excluded.remove(recipe.id) }
                                })) {
                                    HStack(spacing: 10) {
                                        Circle().fill(DinnerTone.color(recipe.id)).frame(width: 14, height: 14).accessibilityHidden(true)
                                        Text(recipe.name)
                                    }
                                }
                                .tint(Color.toggleOn)
                                .frame(minHeight: 48)
                            }
                        }
                    }
                    }
                }
                .padding(.horizontal, 18).padding(.vertical, 20)
            }
            .onAppear { if startWithFoods { proxy.scrollTo("foods", anchor: .top) } }
        }
        .scrollContentBackground(.hidden)
        .background(Color.canvas.ignoresSafeArea())
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                if let error { Text(error).font(.footnote).foregroundStyle(Color.danger) }
                Button(matching ? "Matching your request…" : (initial.slots.isEmpty ? "Plan next week" : "Save and update dinners")) {
                    saveWeek()
                }
                .buttonStyle(KitchenPrimaryStyle())
                .disabled(matching)
            }
            .padding(.horizontal, 18).padding(.vertical, 8)
            .background(Color.canvas.opacity(0.96))
        }
        .sheet(isPresented: $pairing) { HaikuPairingView() }
        .navigationDestination(isPresented: $showPantry) { SundayPantryEditor(draft: $draft) }
        .navigationDestination(isPresented: $showNewDinner) { HouseholdDinnerEditor(original: nil, inThisWeek: false) }
        .onChange(of: foodText) { _, _ in
            matchTask?.cancel()
            matching = false
            needsFoodHelp = false
            error = nil
        }
        .onDisappear { matchTask?.cancel(); matching = false }
    }

    private func group<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Kicker(title, color: .ink)
            content()
        }
    }

    /// One reminder a week, the evening before shopping day. Off until the household turns it on.
    @ViewBuilder private var reminderToggle: some View {
        Toggle(isOn: Binding(get: { reminderOn && draft.shoppingDay != nil }, set: { on in
            guard on else { reminderOn = false; return }
            Task { @MainActor in
                let allowed = await WeeklyReminder.requestPermission()
                reminderOn = allowed
                remindersBlocked = !allowed
            }
        })) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Remind me the evening before").font(.body.weight(.semibold)).foregroundStyle(Color.ink)
                Text(draft.shoppingDay.map { "One reminder, \(Calendar.current.weekdaySymbols[WeeklyReminderSchedule.reminderWeekday(for: $0) - 1]) at 6 PM. Never more than one a week." }
                     ?? "Pick a shopping day to get a reminder.")
                    .font(.footnote).foregroundStyle(Color.inkSecondary)
            }
        }
        .tint(Color.toggleOn)
        .disabled(draft.shoppingDay == nil)
        .frame(minHeight: 48)
        if remindersBlocked {
            WarningText(text: "Notifications are off for Easy Dinners.")
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openNotificationSettingsURLString) { UIApplication.shared.open(url) }
            }
            .frame(minHeight: 44)
        }
    }

    private func dayChip(_ day: ShopWeekday?, title: String) -> some View {
        let selected = draft.shoppingDay == day
        return Button(title) { draft.shoppingDay = day }
            .buttonStyle(ChipStyle(filled: selected))
            .accessibilityLabel(day?.title ?? "Shopping day varies")
            .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var pantryTitle: String {
        let count = draft.pantry.count
        if count > 0 { return "\(count) \(count == 1 ? "food" : "foods") at home" }
        return draft.suggestions.isEmpty ? "Add food you already have" : "Check possible leftovers"
    }

    private var noteText: String { foodText.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var currentMatch: FoodPreferenceMatch? {
        draft.foodNote?.text == noteText ? draft.foodNote?.match : nil
    }

    @ViewBuilder private func matchSummary(_ match: FoodPreferenceMatch) -> some View {
        let recipes = SundayPilot.catalog.recipes
        let preferred = recipes.filter { match.preferredRecipeIds.contains($0.id) }.map(\.name)
        let excluded = recipes.filter { match.excludedRecipeIds.contains($0.id) }.map(\.name)
        VStack(alignment: .leading, spacing: 4) {
            if !preferred.isEmpty { Text("Prioritize · " + preferred.joined(separator: ", ")) }
            if !excluded.isEmpty { Text("Skip · " + excluded.joined(separator: ", ")) }
            if !match.unmatchedFoods.isEmpty { Text("Outside this menu · " + match.unmatchedFoods.joined(separator: ", ")) }
            if preferred.isEmpty && excluded.isEmpty { Text("Haiku found no matching pilot dinners. Edit your words or save with your picks.") }
        }
        .font(.footnote).foregroundStyle(Color.inkSecondary)
        .accessibilityElement(children: .combine)
    }

    private func saveWeek() {
        error = nil
        do {
            draft.budgetCents = try parseMoneyToCents(budget, field: "Dinner budget")
            if draft.tastes == nil { draft.tastes = [] }
            draft.foodNote = noteText.isEmpty ? nil : SundayFoodNote(
                text: noteText, match: currentMatch ?? DinnerRequest(noteText).householdMatch()
            )
            if initial.pickup == nil { try draft.generate(updating: initial) }
            else if draft.people != initial.people || draft.pantry != initial.pantry || draft.dinners != initial.dinners {
                throw ValidationError("Start a new week to change servings, dinners or food at home after pickup.")
            }
            editingBudget = false
            onPlan(draft)
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func findDinners() {
        let text: String
        do { text = try HaikuFoodClient.normalizedText(foodText) }
        catch { self.error = error.localizedDescription; return }
        let client: HaikuFoodClient
        if let paired = HaikuPairing.savedClient() {
            client = paired
        } else if let address = try? validateGatewayURL(model.gatewayURLText) {
            client = HaikuFoodClient(baseURL: address)
        } else {
            error = "AI not connected. Connect Haiku to your Mac to match this request, or save without matching."
            needsFoodHelp = true
            return
        }
        needsFoodHelp = false
        matching = true
        matchTask?.cancel()
        matchTask = Task { @MainActor in
            do {
                let result = try await client.match(text: text)
                guard !Task.isCancelled, noteText == text else { return }
                draft.foodNote = SundayFoodNote(text: text, match: result)
                matching = false
            } catch {
                guard !Task.isCancelled, noteText == text else { return }
                self.error = error.localizedDescription
                needsFoodHelp = true
                matching = false
            }
        }
    }
}

/// A large minus and plus with the value between, sized for a thumb.
private struct BigStepper: View {
    @Binding var value: Int
    let range: ClosedRange<Int>
    let unit: (String, String)

    var body: some View {
        HStack(spacing: 12) {
            Button { value = max(range.lowerBound, value - 1) } label: {
                Image(systemName: "minus").font(.title2.weight(.bold)).frame(width: 56, height: 56)
                    .background(Color.surface, in: Circle())
            }
            .disabled(value <= range.lowerBound)
            .accessibilityLabel("Fewer \(unit.1)")
            Spacer(minLength: 0)
            VStack(spacing: 0) {
                Text("\(value)").font(.numeral(.largeTitle)).monospacedDigit().foregroundStyle(Color.ink)
                Text(value == 1 ? unit.0 : unit.1).font(.subheadline.weight(.semibold)).foregroundStyle(Color.inkSecondary)
            }
            Spacer(minLength: 0)
            Button { value = min(range.upperBound, value + 1) } label: {
                Image(systemName: "plus").font(.title2.weight(.bold)).frame(width: 56, height: 56)
                    .background(Color.surface, in: Circle())
            }
            .disabled(value >= range.upperBound)
            .accessibilityLabel("More \(unit.1)")
        }
        .accessibilityElement(children: .contain)
        .accessibilityValue("\(value) \(value == 1 ? unit.0 : unit.1)")
    }
}


/// Every answer from a small range shown at once, so choosing is one tap.
private struct NumberChoices: View {
    @Binding var value: Int
    let range: ClosedRange<Int>
    let label: (Int) -> String

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 64), spacing: 8)], alignment: .leading, spacing: 8) {
            ForEach(Array(range), id: \.self) { n in
                let selected = value == n
                Button { value = n } label: {
                    Text(label(n)).font(.system(.title3, design: .rounded, weight: .bold))
                        .lineLimit(1).minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .foregroundStyle(selected ? Color.onAction : Color.ink)
                        .background(selected ? Color.actionFill : Color.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? [.isSelected, .isButton] : .isButton)
            }
        }
    }
}
