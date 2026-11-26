import SwiftUI

struct DinnerScheduleSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var draft: SundayWeek
    let save: (SundayWeek) -> Void

    init(week: SundayWeek, save: @escaping (SundayWeek) -> Void) {
        _draft = State(initialValue: week)
        self.save = save
    }

    var body: some View {
        NavigationStack {
            Form {
                ForEach(draft.slots, id: \.self) { id in
                    if let recipe = draft.recipe(for: id) {
                        if draft.cooked?.contains(id) == true {
                            LabeledContent(recipe.name, value: draft.dinnerDays?[id]?.title ?? "Cooked")
                        } else {
                            Menu {
                                Button("No day") { setDay(nil, for: id) }
                                ForEach(ShopWeekday.allCases) { day in
                                    let other = draft.dinnerScheduled(on: day).flatMap { $0 == id ? nil : $0 }
                                    Button(dayLabel(day, other: other, for: id)) { setDay(day, for: id) }
                                        .disabled(other.map { draft.cooked?.contains($0) == true } ?? false)
                                }
                            } label: {
                                LabeledContent(recipe.name, value: draft.dinnerDays?[id]?.title ?? "Choose a day")
                                    .frame(minHeight: 44)
                            }
                        }
                    }
                }
            }
            .screenBackground()
            .navigationTitle("Dinner days")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { save(draft); dismiss() } }
            }
        }
        .presentedTint()
    }

    private func setDay(_ day: ShopWeekday?, for id: String) {
        try? draft.setDinnerDay(day, for: id)
    }

    private func dayLabel(_ day: ShopWeekday, other: String?, for id: String) -> String {
        guard let other, let recipe = draft.recipe(for: other) else { return day.title }
        if draft.cooked?.contains(other) == true { return "\(day.title) · \(recipe.name), cooked" }
        if let previous = draft.dinnerDays?[id] { return "\(day.title) · Move \(recipe.name) to \(previous.title)" }
        return "\(day.title) · Remove the day for \(recipe.name)"
    }
}
