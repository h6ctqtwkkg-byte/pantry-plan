// AI suggestions: an action on Meals, then a sheet for the request, review and ingredient changes.
import SwiftUI

/// Shows an active request, review or error on Meals.
struct AIAction: View {
    @Environment(AppModel.self) private var model
    let open: () -> Void

    var body: some View {
        FlatSection {
            switch model.aiPhase {
            case .running:
                AdaptiveStack {
                    HStack(spacing: 10) {
                        ProgressView()
                        Text("Asking AI…").font(.subheadline.weight(.semibold)).foregroundStyle(Color.ink)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Button("Cancel") { model.cancelAIDraft() }
                        .font(.subheadline.weight(.semibold))
                        .frame(minHeight: 44)
                }
            case .review(let draft):
                Button(action: open) {
                    Label("Review \(draft.candidates.count) AI \(draft.candidates.count == 1 ? "suggestion" : "suggestions")", systemImage: "sparkles")
                }
                .buttonStyle(SecondaryButtonStyle())
            case .failed(let message):
                MessageRow(text: message, tone: .danger, symbol: "exclamationmark.triangle")
                Button("Review AI request", action: open).buttonStyle(SecondaryButtonStyle())
            case .idle, .cancelled:
                EmptyView()
            }
        }
    }
}

struct AIComposerSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let goToPantry: () -> Void
    @FocusState private var requestFocused: Bool
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        @Bindable var model = model
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if model.aiConnected {
                        composer(text: $model.aiRequestText)
                        phaseContent
                        // Large text keeps these in the scroll instead of pinning a tall block.
                        if typeSize.isAccessibilitySize { bottomAction }
                    } else {
                        FlatSection { MessageRow(text: AIError.notConnected.errorDescription!, tone: .caution) }
                    }
                }
            }
            .screenBackground()
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Ask AI")
            .navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .bottom) {
                if !typeSize.isAccessibilitySize { bottomAction.background(.bar) }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { requestFocused = false }
                }
            }
        }
    }

    private func composer(text: Binding<String>) -> some View {
        FlatSection(spacing: 10) {
            Text("What would you like this week?").font(.rounded(.title3)).foregroundStyle(Color.ink).accessibilityAddTraits(.isHeader)
            TextField("What you'd like this week", text: text, prompt: fieldPrompt("For example: quick dinners, no beans"), axis: .vertical)
                .lineLimit(2...5)
                .focused($requestFocused)
                .padding(12)
                .frame(minHeight: 44)
                .inputField()
                .accessibilityLabel("What you'd like this week")
            Text("Your request, household size, dinner count and recorded pantry amounts go to the AI provider through your gateway. Prices and store orders aren't sent. Don't include private or medical details.")
                .font(.footnote).foregroundStyle(Color.inkSecondary).fixedSize(horizontal: false, vertical: true)
            InfoDisclosure(title: "Pantry shared with AI") {
                if model.data.pantry.isEmpty {
                    Text("No pantry amounts recorded. Add what you have in Pantry to help AI choose suitable dinners.")
                } else {
                    ForEach(model.sample.ingredients.filter { (model.data.pantry[$0.id] ?? 0) > 0 }) { ingredient in
                        Text("\(ingredient.name): \(qtyText(model.data.pantry[ingredient.id] ?? 0, ingredient.unit))")
                    }
                }
                Text("AI suggests full recipes. Easy Dinners subtracts what you own when it works out your shopping list.")
            }
        }
    }

    @ViewBuilder private var phaseContent: some View {
        switch model.aiPhase {
        case .running:
            FlatSection {
                HStack(spacing: 10) {
                    ProgressView()
                    Text("Asking AI…").font(.subheadline.weight(.semibold))
                }
                .frame(minHeight: 44)
            }
        case .review(let draft):
            ReviewList(draft: draft)
            if let e = model.planError {
                FlatSection {
                    MessageRow(text: e, tone: .danger, symbol: "exclamationmark.triangle")
                    if model.planNeedsPantryFix {
                        Button("Go to Pantry") {
                            goToPantry()
                            dismiss()
                        }
                        .buttonStyle(SecondaryButtonStyle())
                    }
                }
            }
        case .failed(let message):
            FlatSection {
                MessageRow(text: message, tone: .danger, symbol: "exclamationmark.triangle")
                if model.planNeedsPantryFix {
                    Button("Go to Pantry") { goToPantry(); dismiss() }.buttonStyle(SecondaryButtonStyle())
                }
            }
        case .cancelled:
            FlatSection { MessageRow(text: "Cancelled. Nothing changed.") }
        case .idle:
            EmptyView()
        }
    }

    @ViewBuilder private var bottomAction: some View {
        if model.aiConnected {
            VStack(spacing: 6) {
                switch model.aiPhase {
                case .running:
                    Button("Cancel request") { model.cancelAIDraft() }.buttonStyle(SecondaryButtonStyle())
                case .review(let draft):
                    if model.data.plan?.packPrices?.isEmpty == false {
                        Text("This replaces your planned dinners and clears their list prices and checks. Save the week first to keep them.")
                            .font(.footnote).foregroundStyle(Color.inkSecondary)
                    }
                    Button("Plan with \(draft.accepted.count) kept \(draft.accepted.count == 1 ? "suggestion" : "suggestions")") {
                        requestFocused = false
                        if model.applyAIDraft() != nil { dismiss() }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(draft.accepted.isEmpty)
                    Button("Dismiss suggestions") { model.dismissAIDraft() }
                        .font(.subheadline.weight(.medium))
                        .frame(minHeight: 44)
                        .foregroundStyle(Color.action)
                case .idle, .failed, .cancelled:
                    Button("Get suggestions") {
                        requestFocused = false
                        model.requestAIDraft()
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(model.aiRequestText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
    }
}

private struct ReviewList: View {
    @Environment(AppModel.self) private var model
    let draft: ReviewedDraft

    var body: some View {
        SummaryField {
            Badge(text: "AI draft, not yet planned", tone: .caution, symbol: "sparkles")
            Text(draft.interpretation).font(.subheadline).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
            Text("From \(draft.providerLabel)").font(.footnote).foregroundStyle(Color.inkSecondary)
            if !draft.excludedIngredientNames.isEmpty {
                MessageRow(text: "Left out: \(draft.excludedIngredientNames.joined(separator: ", ")). This only checks recipe ingredient names, so it isn't an allergy check. Always read product labels.", tone: .caution, symbol: "exclamationmark.triangle")
            }
        }
        FlatSection(spacing: 0) {
            SectionTitle("Keep the ones you want").padding(.vertical, 8)
            ForEach(Array(draft.candidates.enumerated()), id: \.element.id) { i, c in
                if i > 0 { RowDivider() }
                candidateRow(c)
            }
            Text("The app, not the AI, works out packages and prices. It only compares the suggestions you keep.")
                .font(.footnote).foregroundStyle(Color.inkSecondary).fixedSize(horizontal: false, vertical: true)
                .padding(.top, 10)
        }
    }

    private func candidateRow(_ c: ReviewedCandidate) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Toggle(isOn: Binding(get: { c.accepted }, set: { model.setCandidateAccepted(c.recipeId, $0) })) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(c.name).font(.body.weight(.semibold)).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
                    Text(c.reason).font(.footnote).foregroundStyle(Color.inkSecondary).fixedSize(horizontal: false, vertical: true)
                    if c.adapted {
                        Badge(text: "AI-adapted, unvalidated", tone: .caution, symbol: "sparkles")
                    } else {
                        Badge(text: "Sample, unvalidated")
                    }
                }
            }
            .tint(Color.toggleOn)
            if c.adapted, let original = model.sample.recipes.first(where: { $0.id == c.recipeId }) {
                AdaptationDetail(candidate: c, original: original, ingredients: model.sample.ingredients)
            }
        }
        .padding(.vertical, 10)
    }
}

/// Read-only comparison, so a shopper can see what the model changed before keeping it.
private struct AdaptationDetail: View {
    let candidate: ReviewedCandidate
    let original: Recipe
    let ingredients: [Ingredient]

    var body: some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: 8) {
                Text("AI-adapted and unvalidated. Quantities weren't tested or reviewed by a person.")
                    .font(.footnote.weight(.semibold)).foregroundStyle(Color.caution)
                    .fixedSize(horizontal: false, vertical: true)
                comparison("Servings", from: "\(original.servings)", to: "\(candidate.servings)",
                           changed: original.servings != candidate.servings)
                ForEach(adaptationRows(original: original, adapted: candidate.ingredients, ingredients: ingredients)) { row in
                    comparison(row.name, from: text(row.originalQty, row.unit, absent: "not in original"),
                               to: text(row.adaptedQty, row.unit, absent: "removed"), changed: row.originalQty != row.adaptedQty)
                }
                Text("Original quantities are for \(original.servings) servings; AI quantities are for \(candidate.servings). The app scales them to your household.")
                    .font(.footnote).foregroundStyle(Color.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.surface, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .padding(.top, 6)
        } label: {
            Text("See what AI changed").font(.subheadline.weight(.medium)).foregroundStyle(Color.action)
        }
        .frame(minHeight: 44)
        .tint(Color.action)
    }

    private func comparison(_ name: String, from: String, to: String, changed: Bool) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(name).font(.footnote.weight(.medium)).foregroundStyle(Color.ink)
            Text("\(from) → \(to)").font(.footnote.weight(changed ? .semibold : .regular)).monospacedDigit()
                .foregroundStyle(changed ? Color.ink : Color.inkSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name): original \(from), AI \(to)\(changed ? "" : ", unchanged")")
    }

    private func text(_ qty: Int?, _ unit: IngredientUnit, absent: String) -> String {
        qty.map { qtyText($0, unit) } ?? absent
    }
}
