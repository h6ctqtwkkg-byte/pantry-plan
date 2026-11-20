import SwiftUI

struct PlanView: View {
    @Environment(AppModel.self) private var model
    @Binding var tab: AppTab
    let openPrices: () -> Void
    let openSettings: () -> Void
    @State private var showEdit = false
    @State private var showAI = false
    @State private var showSaveWeek = false
    @State private var confirmNewWeek = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                weekCard
                AIEntryCard(open: { showAI = true }, openSettings: openSettings)
                results
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .screenBackground()
        .navigationTitle("This week")
        .safeAreaInset(edge: .bottom) { shoppingBar }
        .sheet(isPresented: $showEdit) { EditWeekSheet() }
        .sheet(isPresented: $showAI) { AIComposerSheet(goToPantry: { tab = .pantry }) }
        .sheet(isPresented: $showSaveWeek) { SaveWeekSheet() }
        .confirmationDialog("Start a new week?", isPresented: $confirmNewWeek, titleVisibility: .visible) {
            Button("Start a new week") { model.startNewWeek() }
        } message: {
            Text("Clears this plan and its checklist. Your pantry, prices and saved weeks are kept. The pantry isn't reduced automatically.")
        }
    }

    // MARK: Week overview

    private var weekCard: some View {
        let s = model.data.settings
        return Surface {
            HStack(alignment: .center) {
                SectionTitle("Your week")
                Spacer()
                Button { showEdit = true } label: {
                    Label("Edit", systemImage: "slider.horizontal.3")
                        .font(.subheadline.weight(.semibold))
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .foregroundStyle(Color.brand)
                .accessibilityLabel("Edit week")
            }
            EqualColumnsOrStack(spacing: 8) {
                Metric(label: "People", value: "\(s.people)")
                Metric(label: "Dinners", value: "\(s.dinners)")
                Metric(label: "Budget", value: formatCents(s.budgetCents))
            }
            Button(action: openPrices) {
                HStack(spacing: 6) {
                    PriceSourceBadge(mode: s.priceMode)
                    Image(systemName: "chevron.right").font(.caption2.weight(.semibold)).foregroundStyle(Color.inkSecondary).accessibilityHidden(true)
                    Spacer(minLength: 0)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Opens prices")
            if s.priceMode == .demo {
                Text(SampleData.notice).font(.footnote).foregroundStyle(Color.inkSecondary).fixedSize(horizontal: false, vertical: true)
            }
            planButton
            if let e = model.planError {
                MessageRow(text: e, tone: .danger, symbol: "exclamationmark.triangle")
                if model.planNeedsPantryFix {
                    Button("Go to Pantry") { tab = .pantry }.buttonStyle(SecondaryButtonStyle())
                }
            }
        }
    }

    @ViewBuilder private var planButton: some View {
        let hasCurrentPlan = model.data.plan != nil && !model.planIsStale
        let action = {
            model.commitBudget()
            model.runPlanner()
        }
        if hasCurrentPlan {
            Button(action: { _ = action() }) { Label("Plan again", systemImage: "arrow.clockwise") }
                .buttonStyle(SecondaryButtonStyle())
        } else {
            Button(action: { _ = action() }) { Text("Plan my dinners") }
                .buttonStyle(PrimaryButtonStyle())
        }
    }

    // MARK: Results

    @ViewBuilder private var results: some View {
        if let plan = model.data.plan {
            if let basket = model.currentBasket {
                let catalog = model.priceCatalog
                if model.planIsStale {
                    MessageRow(text: "This plan is for \(plan.people) \(plan.people == 1 ? "person" : "people") and \(plan.slots.count) dinners. Your settings changed, so plan again to match.", tone: .caution, symbol: "exclamationmark.triangle")
                }
                BudgetStatusCard(basket: basket, run: model.currentRun, showRecordPrices: openPrices)
                dinners(plan)
                basketSummary(basket: basket, plan: plan, catalog: catalog)
                AdaptiveStack(spacing: 10) {
                    Button { showSaveWeek = true } label: { Label("Save week", systemImage: "bookmark") }
                        .buttonStyle(SecondaryButtonStyle())
                    Button { confirmNewWeek = true } label: { Label("New week", systemImage: "plus") }
                        .buttonStyle(SecondaryButtonStyle())
                }
            } else {
                MessageRow(text: "This plan can't be priced with the current settings. Plan again.", tone: .danger, symbol: "exclamationmark.triangle")
            }
        } else {
            EmptyStateView(symbol: "fork.knife", title: "No dinners planned yet",
                           message: "Check your week above, then tap Plan my dinners, or ask AI for ideas first.") {
                InfoDisclosure(title: "How planning works") {
                    Text("Pantry Plan checks every combination of the allowed recipes and prices the whole basket by package, after your pantry. Only dinners are planned, not breakfasts, lunches or snacks.")
                }
            }
        }
    }

    private func dinners(_ plan: PlanState) -> some View {
        Surface(spacing: 0) {
            HStack {
                SectionTitle("Dinners")
                Spacer()
                if model.canUndo {
                    Button { model.undo() } label: {
                        Label("Undo swap", systemImage: "arrow.uturn.backward")
                            .font(.subheadline.weight(.semibold))
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .foregroundStyle(Color.brand)
                }
            }
            .frame(minHeight: 44)
            ForEach(Array(plan.slots.enumerated()), id: \.offset) { i, rid in
                if i > 0 { Divider().overlay(Color.hairline) }
                dinnerRow(index: i, recipeId: rid, people: plan.people)
            }
            if let e = model.swapError {
                MessageRow(text: e, tone: .danger, symbol: "exclamationmark.triangle").padding(.top, 8)
            }
            InfoDisclosure(title: "About these recipes") {
                Text("Quantities scale to your household and round up. Recipes are unvalidated samples with no cooking instructions or nutrition claims.")
            }
            .padding(.top, 6)
        }
    }

    private func dinnerRow(index i: Int, recipeId rid: String, people: Int) -> some View {
        AdaptiveStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Dinner \(i + 1)").font(.caption.weight(.semibold)).foregroundStyle(Color.brand)
                Text(model.recipeName(rid)).font(.body.weight(.semibold)).foregroundStyle(Color.ink)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 6) {
                    Text("Serves \(people)").font(.footnote).foregroundStyle(Color.inkSecondary)
                    if rid.hasPrefix("ai-") { Badge(text: "AI-adapted", tone: .caution, symbol: "sparkles") } else { SampleBadge() }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            let options = model.sample.recipes.filter { $0.id != rid && model.allowedIds.contains($0.id) }
            if !options.isEmpty {
                Menu {
                    ForEach(options) { r in Button(r.name) { model.swap(dinner: i, to: r.id) } }
                } label: {
                    Label("Swap", systemImage: "arrow.triangle.2.circlepath")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 12)
                        .frame(minHeight: 44)
                        .background(Color.well, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
                        .foregroundStyle(Color.brand)
                }
                .accessibilityLabel("Swap dinner \(i + 1)")
            }
        }
        .padding(.vertical, 10)
    }

    private func basketSummary(basket: Basket, plan: PlanState, catalog: Catalog) -> some View {
        Surface(spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                SectionTitle("Basket")
                Spacer()
                Text(basketTotalText(basket)).font(.headline).monospacedDigit().foregroundStyle(Color.ink)
                    .multilineTextAlignment(.trailing)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text("\(itemCountText(basket.purchaseLines.count)), whole packages, before tax and fees").font(.footnote).foregroundStyle(Color.inkSecondary)
            NavigationLink {
                BasketDetailScreen(basket: basket, people: plan.people, dinners: plan.slots.count, showStoreStatus: true,
                                   productOf: { model.product($0, in: catalog) })
            } label: {
                HStack {
                    Text("See basket details").font(.subheadline.weight(.semibold))
                    Spacer()
                    Image(systemName: "chevron.right").font(.caption.weight(.semibold)).accessibilityHidden(true)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
                .foregroundStyle(Color.brand)
            }
        }
    }

    /// The main next step, always within reach once there's something to buy.
    @ViewBuilder private var shoppingBar: some View {
        if let basket = model.currentBasket, !basket.purchaseLines.isEmpty {
            let summary = "\(itemCountText(basket.purchaseLines.count)), \(basketTotalText(basket))"
            Button { tab = .shop } label: {
                // One line when it fits; stacked for long summaries and large text.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) {
                        Label("Go shopping", systemImage: "cart")
                        Spacer(minLength: 8)
                        Text(summary).font(.subheadline.weight(.medium)).monospacedDigit()
                    }
                    VStack(spacing: 2) {
                        Label("Go shopping", systemImage: "cart")
                        Text(summary).font(.subheadline.weight(.medium)).monospacedDigit()
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 6)
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(.bar)
        }
    }
}

/// Equal columns while the widest child fits in one at its natural size; otherwise full-width rows.
/// Large values and large text stack instead of wrapping or squeezing a neighbor.
private struct EqualColumnsOrStack: Layout {
    var spacing: CGFloat = 8

    private func columnWidth(_ subviews: Subviews, available: CGFloat) -> CGFloat? {
        let widest = subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0
        let width = (available - spacing * CGFloat(subviews.count - 1)) / CGFloat(max(subviews.count, 1))
        return widest <= width ? width : nil
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let ideals = subviews.map { $0.sizeThatFits(.unspecified) }
        let natural = (ideals.map(\.width).max() ?? 0) * CGFloat(subviews.count) + spacing * CGFloat(max(subviews.count - 1, 0))
        let available = proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? natural
        if let column = columnWidth(subviews, available: available) {
            let height = subviews.map { $0.sizeThatFits(ProposedViewSize(width: column, height: nil)).height }.max() ?? 0
            return CGSize(width: available, height: height)
        }
        let heights = subviews.map { $0.sizeThatFits(ProposedViewSize(width: available, height: nil)).height }
        return CGSize(width: available, height: heights.reduce(0, +) + spacing * CGFloat(max(subviews.count - 1, 0)))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        if let column = columnWidth(subviews, available: bounds.width) {
            let size = ProposedViewSize(width: column, height: bounds.height)
            for (i, subview) in subviews.enumerated() {
                subview.place(at: CGPoint(x: bounds.minX + CGFloat(i) * (column + spacing), y: bounds.minY), anchor: .topLeading, proposal: size)
            }
        } else {
            var y = bounds.minY
            for subview in subviews {
                let height = subview.sizeThatFits(ProposedViewSize(width: bounds.width, height: nil)).height
                subview.place(at: CGPoint(x: bounds.minX, y: y), anchor: .topLeading, proposal: ProposedViewSize(width: bounds.width, height: height))
                y += height + spacing
            }
        }
    }
}

private struct Metric: View {
    let label: String
    let value: String
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.caption).foregroundStyle(Color.inkSecondary)
            Text(value).font(.title3.weight(.semibold)).monospacedDigit().foregroundStyle(Color.ink)
        }
        .padding(10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(Color.canvas, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// Household, budget, recipes and price source, kept out of the overview until needed.
struct EditWeekSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @FocusState private var budgetFocused: Bool

    var body: some View {
        @Bindable var model = model
        NavigationStack {
            Form {
                Section {
                    Stepper(value: Binding(get: { model.data.settings.people }, set: { model.setPeople($0) }),
                            in: DinnerLimits.minPeople...DinnerLimits.maxPeople) {
                        LabeledContent("People", value: "\(model.data.settings.people)")
                    }
                    Stepper(value: Binding(get: { model.data.settings.dinners }, set: { model.setDinners($0) }),
                            in: DinnerLimits.minDinners...DinnerLimits.maxDinners) {
                        LabeledContent("Dinners", value: "\(model.data.settings.dinners)")
                    }
                    HStack(spacing: 6) {
                        Text("Budget")
                        Spacer()
                        Text("$").foregroundStyle(Color.inkSecondary)
                        TextField("60.00", text: $model.budgetText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .fixedSize(horizontal: true, vertical: false)
                            .focused($budgetFocused)
                            .onSubmit { model.commitBudget() }
                            .accessibilityLabel("Grocery budget in dollars")
                    }
                    .frame(minHeight: 44)
                } footer: {
                    if let e = model.budgetError {
                        Text(e).foregroundStyle(Color.danger)
                    } else {
                        Text("Budget covers these dinners only, before tax and fees.")
                    }
                }
                .listRowBackground(Color.surface)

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
                    ForEach(model.sample.recipes) { r in
                        Toggle(r.name, isOn: Binding(get: { !model.data.settings.excludedRecipeIds.contains(r.id) },
                                                     set: { model.setAllowed(r.id, $0) }))
                            .tint(Color.brand)
                    }
                } header: {
                    Text("Recipes the planner may use (\(model.allowedIds.count) of \(model.sample.recipes.count))")
                } footer: {
                    Text("These are unvalidated sample recipes.")
                }
                .listRowBackground(Color.surface)
            }
            .screenBackground()
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Edit week")
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: budgetFocused) { _, focused in if !focused { model.commitBudget() } }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        budgetFocused = false
                        model.commitBudget()
                        if model.budgetError == nil { dismiss() }
                    }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { budgetFocused = false }
                }
            }
        }
    }
}

struct SaveWeekSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var name = "Week of \(Date().formatted(.dateTime.month(.abbreviated).day()))"
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $name)
                } footer: {
                    Text("Saves the dinners, the prices used, your pantry at this moment, the basket and checklist. Later changes won't alter it.")
                }
                .listRowBackground(Color.surface)
                if let error { Section { Text(error).foregroundStyle(Color.danger) }.listRowBackground(Color.surface) }
            }
            .screenBackground()
            .navigationTitle("Save this week")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        do { try model.saveWeek(named: name); dismiss() } catch { self.error = (error as? ValidationError)?.message ?? "Couldn't save." }
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
