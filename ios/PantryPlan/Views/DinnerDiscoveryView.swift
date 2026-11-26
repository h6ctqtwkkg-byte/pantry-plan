import SwiftUI

struct DinnerDiscoverySheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @FocusState private var typing: Bool
    let week: SundayWeek
    let target: DinnerDiscovery.Target
    var initialText = ""
    let updatePreferences: (SundayWeek) -> Void
    let useDinners: ([String]) -> Void
    let openManualPicker: () -> Void
    let openPantry: (String) -> Void

    @State private var text = ""
    @State private var submittedText = ""
    @State private var request = DinnerRequest()
    @State private var recommendations: [DinnerRecommendation] = []
    @State private var excludedFromResults: Set<String> = []
    @State private var onePick = false
    @State private var preview: SundayMenu?
    @State private var busy = false
    @State private var issue: String?
    @State private var generation: GenerationRequest?
    @State private var photoCredits: DinnerExamplePhoto?
    @State private var proposedTarget: String?
    @State private var searchTask: Task<Void, Never>?

    private struct GenerationRequest: Identifiable {
        let id = UUID()
        let text: String
    }

    private var effectiveTarget: DinnerDiscovery.Target {
        proposedTarget.map(DinnerDiscovery.Target.replace) ?? target
    }
    private var candidates: [DinnerRecommendation] {
        recommendations.filter { !excludedFromResults.contains($0.id) }
    }
    private var awaitingSearch: Bool {
        text.trimmingCharacters(in: .whitespacesAndNewlines) != submittedText
    }
    private var isReplacing: Bool {
        if case .replace = effectiveTarget { return true }
        return false
    }
    private var currentRecipe: Recipe? {
        guard case .replace(let id) = effectiveTarget else { return nil }
        return SundayPilot.catalog.recipes.first { $0.id == id }
    }
    private var canSuggestWeek: Bool { !isReplacing && (week.cooked ?? []).isEmpty }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    input
                    if let currentRecipe { replacementContext(currentRecipe) }
                    if canSuggestWeek && text.isEmpty && submittedText.isEmpty {
                        Button(action: requestDifferentWeek) {
                            if typeSize.isAccessibilitySize {
                                Text("Suggest a week")
                            } else {
                                Label("Suggest a whole week", systemImage: "calendar")
                            }
                        }
                        .buttonStyle(ChipStyle())
                    }
                    if awaitingSearch {
                        Text("Search to see dinners for this request.")
                            .font(.subheadline).foregroundStyle(Color.inkSecondary)
                    } else if busy {
                        HStack {
                            ProgressView()
                            Text("Planning your week…")
                            Spacer()
                            Button("Cancel", action: cancelSearch)
                                .frame(minHeight: 44)
                        }
                        .padding(.horizontal, 4)
                    } else if let preview {
                        weekPreview(preview)
                    } else if let issue {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(issue).foregroundStyle(Color.inkSecondary)
                            Button("See dinner ideas") { text = ""; submit("") }.buttonStyle(ChipStyle())
                        }
                    } else if effectiveTarget == .add && (week.slots.count == DinnerLimits.maxDinners || request.wantsReplacement) {
                        replacementPicker
                    } else if candidates.isEmpty {
                        emptyResults
                    } else {
                        resultList
                    }
                    if !awaitingSearch { footer }
                }
                .padding(18)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color.canvas.ignoresSafeArea())
            .navigationTitle(isReplacing ? "Swap a dinner" : "Find dinners")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } }
                if typeSize.isAccessibilitySize {
                    ToolbarItem(placement: .principal) {
                        Text(isReplacing ? "Swap" : "Find")
                            .font(.headline).lineLimit(1)
                            .accessibilityAddTraits(.isHeader)
                    }
                }
                if !isReplacing {
                    ToolbarItem(placement: .primaryAction) {
                        Menu("More", systemImage: "ellipsis.circle") {
                            Button("Browse all dinners", systemImage: "list.bullet", action: openManualPicker)
                            Button("Food at home", systemImage: "cabinet") { openPantry("") }
                            Button("Family dinners", systemImage: "heart") { text = "Family dinners"; submit(text) }
                            Button("Minimal cleanup", systemImage: "frying.pan") { text = "Minimal cleanup"; submit(text) }
                            if canSuggestWeek {
                                if !text.isEmpty || !submittedText.isEmpty {
                                    Button("Suggest a different week", systemImage: "calendar", action: requestDifferentWeek)
                                }
                                Button("Find a cheaper week", systemImage: "dollarsign", action: requestCheaperWeek)
                            }
                        }
                        .accessibilityLabel("Dinner and week options")
                    }
                }
            }
            .task {
                text = initialText
                submit(initialText)
                #if DEBUG && targetEnvironment(simulator)
                if KitchenLaunch.value("ppFakeIdeas") != nil && request.allowsGeneration {
                    generation = GenerationRequest(text: initialText)
                }
                #endif
            }
            .onChange(of: text) { if busy && awaitingSearch { cancelSearch() } }
            .onDisappear(perform: cancelSearch)
            .sheet(item: $photoCredits) { photo in DinnerExamplePhotoCredits(photo: photo) }
            .sheet(item: $generation) { item in
                DinnerIdeasSheet(week: week, initialText: item.text, replacementID: currentRecipe?.id,
                                 save: { updated in
                    useDinners(updated.slots)
                    dismiss()
                })
            }
        }
        .presentedTint()
    }

    private var input: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("What sounds good?")
                .font(.system(.title2, design: .rounded, weight: .bold))
                .foregroundStyle(Color.ink)
                .accessibilityAddTraits(.isHeader)
            HStack(spacing: 8) {
                TextField("Describe the dinner you want", text: $text,
                          prompt: Text("Try “under 20 minutes”").foregroundColor(.inkSecondary))
                    .focused($typing)
                    .submitLabel(.search)
                    .onSubmit { submit(text) }
                    .padding(.horizontal, 12)
                    .frame(minHeight: 48)
                    .inputField()
                Button { submit(text) } label: {
                    Image(systemName: "magnifyingglass")
                        .font(.title3.weight(.semibold))
                        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                        .frame(width: 48, height: 48)
                        .foregroundStyle(Color.onAction)
                        .background(Color.actionFill, in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Search dinners")
            }
            Group {
                if typeSize.isAccessibilitySize {
                    Menu("Filters") { quickChoices }
                        .buttonStyle(ChipStyle())
                } else {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 6) { quickChoices }
                        VStack(alignment: .leading, spacing: 6) { quickChoices }
                    }
                }
            }
            .padding(.top, 2)
        }
    }

    @ViewBuilder private var quickChoices: some View {
        quickChoice("Quick", query: "Quick and easy")
        quickChoice("Low cost", query: "Cheap")
        quickChoice("Use what I have", query: "Use what I have")
    }

    private func quickChoice(_ name: String, query: String) -> some View {
        Button(name) { text = query; submit(query) }
            .buttonStyle(ChipStyle(filled: submittedText == query))
            .accessibilityAddTraits(submittedText == query ? .isSelected : [])
    }

    private func replacementContext(_ recipe: Recipe) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text("Replacing \(recipe.name)")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.inkSecondary)
            Spacer(minLength: 8)
            preferenceMenu(for: recipe)
        }
    }

    private var resultList: some View {
        let limit = onePick ? 1 : 3
        let shown = submittedText.isEmpty ? DinnerDiscovery.variedPreview(candidates, limit: limit) : Array(candidates.prefix(limit))
        return VStack(alignment: .leading, spacing: 10) {
            let headerLayout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
                                                            : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
            headerLayout {
                Text(onePick ? "Our pick" : (submittedText.isEmpty && !isReplacing ? "Dinners for you" : "Dinner ideas"))
                    .font(.headline)
                    .foregroundStyle(Color.ink)
                    .accessibilityAddTraits(.isHeader)
                if !typeSize.isAccessibilitySize { Spacer() }
                if !onePick {
                    Button("Pick for me") { onePick = true }
                        .font(.subheadline.weight(.semibold))
                        .frame(minHeight: 44)
                }
            }
            ForEach(shown) { item in dinnerCard(item) }
            if candidates.count > limit {
                Button("Show something else") {
                    excludedFromResults.formUnion(shown.map(\.id))
                }
                .buttonStyle(ChipStyle())
            }
        }
    }

    private func dinnerCard(_ item: DinnerRecommendation) -> some View {
        let details = DinnerDetails.samples[item.id]
        let photo = DinnerSuggestionPhoto(recipeID: item.id)
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                                                   : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
        return VStack(alignment: .leading, spacing: 8) {
            layout {
                photo.picture(size: 88)
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.recipe.name)
                        .font(.system(.headline, design: .rounded, weight: .bold))
                        .foregroundStyle(Color.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text(details?.description ?? sundayUsesLine(item.recipe))
                        .font(.subheadline)
                        .foregroundStyle(Color.inkSecondary)
                    if let details {
                        Text("About \(details.time(for: week.people)) min")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Color.inkSecondary)
                    }
                    if let example = photo.example { creditButton(example) }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            Text(costNote(item))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.ink)
            if item.pantryIngredients > 0 {
                Text(item.pantryIngredients == 1 ? "Uses food you have at home" : "Uses \(item.pantryIngredients) groceries you have at home")
                    .font(.footnote).foregroundStyle(Color.inkSecondary)
            } else if item.sharedIngredients > 1 {
                Text("Shares \(item.sharedIngredients) groceries with your week")
                    .font(.footnote).foregroundStyle(Color.inkSecondary)
            }
            ViewThatFits(in: .horizontal) {
                HStack { dinnerActions(item) }
                VStack(alignment: .leading, spacing: 4) { dinnerActions(item) }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.surface, in: RoundedRectangle(cornerRadius: 18))
    }

    private func creditButton(_ photo: DinnerExamplePhoto) -> some View {
        Button {
            photoCredits = photo
        } label: {
            Label("Example photo", systemImage: "info.circle")
                .font(.footnote)
                .foregroundStyle(Color.inkSecondary)
                .frame(minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens the photo credit and license")
    }

    @ViewBuilder private func dinnerActions(_ item: DinnerRecommendation) -> some View {
        Button(isReplacing ? "Swap in" : "Add dinner") {
            useDinners(item.slots)
            dismiss()
        }
        .buttonStyle(ChipStyle(filled: true))
        .accessibilityLabel(isReplacing ? "Swap in \(item.recipe.name)" : "Add \(item.recipe.name)")
        preferenceMenu(for: item.recipe)
    }

    private func preferenceMenu(for recipe: Recipe) -> some View {
        let favorite = week.favorites.contains(recipe.id)
        let skipped = week.excluded.contains(recipe.id)
        return Menu {
            Button(favorite ? "Remove favorite" : "Save as a favorite", systemImage: favorite ? "heart.slash" : "heart") {
                var changed = week
                if favorite { changed.favorites.remove(recipe.id) } else { changed.favorites.insert(recipe.id) }
                updatePreferences(changed)
            }
            Button(skipped ? "Suggest again" : "Never suggest again", systemImage: "eye.slash") {
                var changed = week
                if skipped { changed.excluded.remove(recipe.id) }
                else { changed.excluded.insert(recipe.id); changed.favorites.remove(recipe.id) }
                updatePreferences(changed)
                if !skipped { excludedFromResults.insert(recipe.id) }
                else { excludedFromResults.remove(recipe.id) }
            }
        } label: {
            Image(systemName: favorite ? "heart.fill" : "ellipsis")
                .font(.body.weight(.semibold))
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel("Preferences for \(recipe.name)")
        .accessibilityValue(favorite ? "Favorite" : "")
    }

    private func weekPreview(_ menu: SundayMenu) -> some View {
        let current = (try? week.currentMenu())?.basket.totals.subtotalCents
        let cost = menu.basket.totals.subtotalCents
        return VStack(alignment: .leading, spacing: 12) {
            Text("\(menu.slots.count) dinners for \(week.people)")
                .font(.title3.weight(.bold)).accessibilityAddTraits(.isHeader)
            ForEach(Array(zip(menu.slots, menu.basket.meals)), id: \.0) { recipeID, meal in
                let photo = DinnerSuggestionPhoto(recipeID: recipeID)
                HStack(spacing: 10) {
                    photo.picture(size: 48)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(meal.name).font(.subheadline)
                        if let example = photo.example { creditButton(example) }
                    }
                }
            }
            if let cost {
                Text("\(formatCents(cost)) for the week · example prices").font(.subheadline.weight(.semibold))
                if let current, current != cost {
                    Text("\(formatCents(abs(current - cost))) \(cost < current ? "less" : "more") than your current week")
                        .font(.footnote).foregroundStyle(Color.inkSecondary)
                } else if request.budget, current == cost {
                    Text("Same estimated cost as your current week").font(.footnote).foregroundStyle(Color.inkSecondary)
                }
                if cost > week.budgetCents {
                    WarningText(text: "\(formatCents(cost - week.budgetCents)) over your dinner budget")
                }
            } else {
                Text("Some prices are missing. Week total unavailable.").font(.footnote)
            }
            Button(menu.slots == week.slots ? "Keep these dinners" : "Use this week") {
                useDinners(menu.slots)
                dismiss()
            }
            .buttonStyle(KitchenPrimaryStyle())
        }
        .foregroundStyle(Color.ink)
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.surface, in: RoundedRectangle(cornerRadius: 18))
    }

    private var replacementPicker: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(request.dayForReplacement.map { "Which dinner did you plan for \($0)?" }
                 ?? (week.slots.count == DinnerLimits.maxDinners ? "You have seven dinners. Which one should we swap?" : "Which dinner should we swap?"))
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            ForEach(week.slots, id: \.self) { id in
                if let recipe = SundayPilot.catalog.recipes.first(where: { $0.id == id }), week.cooked?.contains(id) != true {
                    Button(recipe.name, systemImage: "arrow.left.arrow.right") {
                        proposedTarget = id
                        submit(submittedText)
                    }
                    .frame(minHeight: 44)
                }
            }
        }
        .foregroundStyle(Color.ink)
    }

    private var emptyResults: some View {
        VStack(alignment: .leading, spacing: 8) {
            if request.pantry {
                let name = requestedGrocery
                Text(name.map { "How much \($0.lowercased()) do you have?" }
                     ?? (week.pantry.isEmpty ? "What food do you have at home?" : "No matches with the food available."))
                    .font(.headline)
                Button("Review food at home") { openPantry(name ?? "") }.buttonStyle(ChipStyle())
            } else {
                Text("No dinners match yet.").font(.headline)
                if !submittedText.isEmpty {
                    Button("See more dinner ideas") { text = ""; submit("") }.buttonStyle(ChipStyle())
                } else if !isReplacing {
                    Button("Browse all dinners", action: openManualPicker).buttonStyle(ChipStyle())
                } else {
                    Text("Try another search or pick a different dinner to swap on Plan.")
                        .font(.subheadline).foregroundStyle(Color.inkSecondary)
                }
            }
        }
        .foregroundStyle(Color.ink)
    }

    private var requestedGrocery: String? {
        guard request.required.count == 1, request.required[0].count == 1,
              let id = request.required[0].first else { return nil }
        return SundayPilot.sampleCatalog.ingredients.first { $0.id == id }?.name
    }

    @ViewBuilder private var footer: some View {
        if !busy && preview == nil && candidates.isEmpty && !submittedText.isEmpty && request.allowsGeneration {
            Button("Ask Haiku for a new recipe", systemImage: "sparkles") {
                generation = GenerationRequest(text: submittedText)
            }
            .buttonStyle(ChipStyle())
        }
    }

    private func requestDifferentWeek() {
        text = "Plan a different week"
        submit(text)
    }

    private func requestCheaperWeek() {
        text = "Make this week cheaper"
        submit(text)
    }

    private func costNote(_ item: DinnerRecommendation) -> String {
        guard let difference = item.difference else { return "Week cost unavailable" }
        if item.additionalPackages == 0 && difference == 0 { return "No extra groceries to buy" }
        if difference == 0 { return "Same week cost · example prices" }
        return "\(formatCents(abs(difference))) \(difference > 0 ? "more" : "less") for the week · example prices"
    }

    private func submit(_ input: String) {
        cancelSearch()
        typing = false
        excludedFromResults = []
        onePick = input.lowercased().trimmingCharacters(in: .whitespacesAndNewlines) == "pick for me"
        recommendations = []
        preview = nil
        issue = nil
        submittedText = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard submittedText.count <= HaikuFoodClient.maxTextLength else {
            issue = "Keep your dinner request to 500 characters or fewer."
            return
        }
        let previousDay = request.dayForReplacement
        request = DinnerRequest(submittedText)
        if let unsupported = request.unsupported { issue = unsupported; return }
        if target == .add, let day = request.dayForReplacement {
            if previousDay != day { proposedTarget = nil }
            if let id = week.dinnerScheduled(onEnglishWeekday: day) {
                guard week.cooked?.contains(id) != true else {
                    issue = "You already cooked \(day)’s dinner. Try a different day."
                    return
                }
                proposedTarget = id
            }
        }
        // The catalog and household are captured before starting work so a live update can’t change the search.
        let catalog = SundayPilot.catalog
        if request.wholeWeek && !isReplacing {
            let household = week
            let query = request
            busy = true
            searchTask = Task { @MainActor in
                let calculation = Task.detached(priority: .userInitiated) {
                    try DinnerDiscovery.suggestedWeek(for: query, week: household, catalog: catalog)
                }
                do {
                    let result = try await withTaskCancellationHandler {
                        try await calculation.value
                    } onCancel: { calculation.cancel() }
                    guard !Task.isCancelled else { return }
                    preview = result
                } catch {
                    guard !Task.isCancelled else { return }
                    issue = error.localizedDescription
                }
                busy = false
            }
        } else if request.wholeWeek {
            issue = "Search for one dinner here. Use Find dinners for me on Plan to change the whole week."
        } else {
            do { recommendations = try DinnerDiscovery.recommendations(for: request, week: week, target: effectiveTarget, catalog: catalog) }
            catch { issue = error.localizedDescription }
        }
    }

    private func cancelSearch() {
        searchTask?.cancel()
        searchTask = nil
        busy = false
    }
}
