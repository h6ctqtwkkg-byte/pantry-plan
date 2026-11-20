// AI suggestions: an entry point on Plan, then a sheet for the request, review and ingredient changes.
import SwiftUI

/// Sits near the top of Plan and always says what state AI is in.
struct AIEntryCard: View {
    @Environment(AppModel.self) private var model
    let open: () -> Void
    let openSettings: () -> Void

    var body: some View {
        if !model.aiConnected {
            entry(title: "AI not connected", detail: "The planner works without it. Set up a gateway in Settings.",
                  symbol: "sparkles", fill: .surface, action: openSettings)
        } else {
            switch model.aiPhase {
            case .running:
                Surface(fill: .brandTint) {
                    AdaptiveStack {
                        HStack(spacing: 10) {
                            ProgressView()
                            Text("Asking AI…").font(.subheadline.weight(.semibold)).foregroundStyle(Color.ink)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Button("Cancel") { model.cancelAIDraft() }
                            .font(.subheadline.weight(.semibold))
                            .frame(minHeight: 44)
                            .foregroundStyle(Color.brand)
                    }
                }
            case .review(let draft):
                entry(title: "\(draft.candidates.count) AI \(draft.candidates.count == 1 ? "suggestion" : "suggestions") to review",
                      detail: "Nothing changes until you plan with the ones you keep.", symbol: "sparkles", fill: .brandTint, action: open)
            case .failed(let message):
                entry(title: "Ask AI for dinner ideas", detail: message, symbol: "exclamationmark.triangle", fill: .brandTint, action: open)
            case .idle, .cancelled:
                entry(title: "Ask AI for dinner ideas", detail: "Say what you'd like, then review before anything changes.",
                      symbol: "sparkles", fill: .brandTint, action: open)
            }
        }
    }

    private func entry(title: String, detail: String, symbol: String, fill: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: symbol).font(.title3).foregroundStyle(Color.brand).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(Color.ink)
                    Text(detail).font(.footnote).foregroundStyle(Color.inkSecondary).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(Color.inkSecondary).accessibilityHidden(true)
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .padding(16)
            .background(fill, in: RoundedRectangle(cornerRadius: Radius.surface, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct AIComposerSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let goToPantry: () -> Void
    @FocusState private var requestFocused: Bool

    var body: some View {
        @Bindable var model = model
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if model.aiConnected {
                        composer(text: $model.aiRequestText)
                        phaseContent
                    } else {
                        MessageRow(text: AIError.notConnected.errorDescription!, tone: .caution)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }
            .screenBackground()
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Ask AI")
            .navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .bottom) { bottomAction }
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
        Surface {
            Text("What would you like this week?").font(.headline).foregroundStyle(Color.ink)
            TextField("For example: quick dinners, no beans", text: text, axis: .vertical)
                .lineLimit(2...5)
                .focused($requestFocused)
                .padding(12)
                .frame(minHeight: 44)
                .inputField()
                .accessibilityLabel("What you'd like this week")
            Text("Your words go to the AI provider through the gateway set in Settings. Don't include private or medical details.")
                .font(.footnote).foregroundStyle(Color.inkSecondary).fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder private var phaseContent: some View {
        switch model.aiPhase {
        case .running:
            Surface {
                HStack(spacing: 10) {
                    ProgressView()
                    Text("Asking AI…").font(.subheadline.weight(.semibold))
                }
                .frame(minHeight: 44)
            }
        case .review(let draft):
            ReviewList(draft: draft)
            if let e = model.planError {
                MessageRow(text: e, tone: .danger, symbol: "exclamationmark.triangle")
                if model.planNeedsPantryFix {
                    Button("Go to Pantry") {
                        goToPantry()
                        dismiss()
                    }
                    .buttonStyle(SecondaryButtonStyle())
                }
            }
        case .failed(let message):
            MessageRow(text: message, tone: .danger, symbol: "exclamationmark.triangle")
        case .cancelled:
            MessageRow(text: "Cancelled. Nothing changed.")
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
                    Button("Plan with \(draft.accepted.count) kept \(draft.accepted.count == 1 ? "suggestion" : "suggestions")") {
                        requestFocused = false
                        if model.applyAIDraft() != nil { dismiss() }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(draft.accepted.isEmpty)
                    Button("Dismiss suggestions") { model.dismissAIDraft() }
                        .font(.subheadline.weight(.medium))
                        .frame(minHeight: 44)
                        .foregroundStyle(Color.brand)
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
            .background(.bar)
        }
    }
}

private struct ReviewList: View {
    @Environment(AppModel.self) private var model
    let draft: ReviewedDraft

    var body: some View {
        Surface {
            Badge(text: "AI draft, not yet planned", tone: .caution, symbol: "sparkles")
            Text(draft.interpretation).font(.subheadline).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
            Text("From \(draft.providerLabel)").font(.footnote).foregroundStyle(Color.inkSecondary)
            if !draft.excludedIngredientNames.isEmpty {
                MessageRow(text: "Left out: \(draft.excludedIngredientNames.joined(separator: ", ")). This only checks recipe ingredient names, so it isn't an allergy check. Always read product labels.", tone: .caution, symbol: "exclamationmark.triangle")
            }
        }
        Surface(spacing: 0) {
            SectionTitle("Keep the ones you want").padding(.bottom, 8)
            ForEach(Array(draft.candidates.enumerated()), id: \.element.id) { i, c in
                if i > 0 { Divider().overlay(Color.hairline) }
                candidateRow(c)
            }
        }
        Text("The app, not the AI, works out packages and prices. It only compares the suggestions you keep.")
            .font(.footnote).foregroundStyle(Color.inkSecondary).fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 4)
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
                        SampleBadge()
                    }
                }
            }
            .tint(Color.brand)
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
            .background(Color.canvas, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
            .padding(.top, 6)
        } label: {
            Text("See what AI changed").font(.subheadline.weight(.medium)).foregroundStyle(Color.brand)
        }
        .frame(minHeight: 44)
        .tint(Color.brand)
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
