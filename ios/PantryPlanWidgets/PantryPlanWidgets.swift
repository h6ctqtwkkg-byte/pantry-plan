import ActivityKit
import SwiftUI
import WidgetKit

@main
struct PantryPlanWidgets: WidgetBundle {
    var body: some Widget {
        TonightWidget()
        ShoppingCountActivity()
    }
}

/// Ink and Saffron, matching the app (the widget can't reach the app's theme file).
private extension Color {
    init(light: UInt32, dark: UInt32) {
        self = Color(UIColor { trait in
            let v = trait.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255,
                           blue: CGFloat(v & 0xFF) / 255, alpha: 1)
        })
    }
    static let ppCanvas = Color(light: 0xFFFDF8, dark: 0x121110)
    static let ppInk = Color(light: 0x1B1A17, dark: 0xF5F2EC)
    static let ppSecondary = Color(light: 0x55514A, dark: 0xBEB8AD)
    static let ppHighlight = Color(light: 0xFFE596, dark: 0x2B2410)
    static let ppTrack = Color(light: 0xE8CB72, dark: 0x4F4425)
    static let ppMeter = Color(light: 0x1B1A17, dark: 0xFFC83D)
}

// MARK: Tonight's dinner

struct TonightEntry: TimelineEntry {
    let date: Date
    let snapshot: PantrySnapshot
}

struct TonightProvider: TimelineProvider {
    static let sample = PantrySnapshot(tonight: "Sheet-pan chicken fajitas", tonightNumber: 2, cooked: 1, dinners: 5,
                                       listKey: "sample", items: [.init(id: "a", name: "Bell peppers", detail: "3× 1 pepper", checked: false)],
                                       updatedAt: Date())
    func placeholder(in context: Context) -> TonightEntry { TonightEntry(date: Date(), snapshot: Self.sample) }
    func getSnapshot(in context: Context, completion: @escaping (TonightEntry) -> Void) {
        let saved = PantryShared.load()
        completion(TonightEntry(date: Date(), snapshot: context.isPreview && saved.dinners == 0 ? Self.sample : saved))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<TonightEntry>) -> Void) {
        // The app reloads the widget whenever the week or list changes; no polling.
        completion(Timeline(entries: [TonightEntry(date: Date(), snapshot: PantryShared.load())], policy: .never))
    }
}

struct TonightWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TonightWidget", provider: TonightProvider()) { entry in
            TonightView(snapshot: entry.snapshot)
        }
        .configurationDisplayName("Tonight’s dinner")
        .description("The next dinner to cook, and how the shopping is going.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
    }
}

struct TonightView: View {
    let snapshot: PantrySnapshot
    @Environment(\.widgetFamily) private var family

    private var headline: String {
        if let tonight = snapshot.tonight { return tonight }
        return snapshot.dinners > 0 ? "Every dinner cooked" : "Plan your week"
    }
    private var progress: String { "\(snapshot.cooked) of \(snapshot.dinners) cooked" }

    var body: some View {
        switch family {
        case .accessoryInline:
            Text(snapshot.tonight.map { "Tonight: \($0)" } ?? headline)
                .widgetURL(URL(string: "pantryplan://cook"))
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 1) {
                Text("Tonight").font(.caption.weight(.bold))
                Text(headline).font(.headline).lineLimit(2)
                if snapshot.dinners > 0 { Text(progress).font(.caption) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .containerBackground(for: .widget) { Color.clear }
            .widgetURL(URL(string: "pantryplan://cook"))
        case .systemMedium:
            HStack(alignment: .top, spacing: 14) {
                tonightColumn
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                Link(destination: URL(string: "pantryplan://shop")!) { shoppingColumn }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
            .containerBackground(for: .widget) { Color.ppCanvas }
            .widgetURL(URL(string: "pantryplan://cook"))
        default:
            tonightColumn
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .containerBackground(for: .widget) { Color.ppHighlight }
                .widgetURL(URL(string: snapshot.dinners > 0 ? "pantryplan://cook" : "pantryplan://plan"))
        }
    }

    private var tonightColumn: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(snapshot.tonightNumber.map { "Tonight · dinner \($0)" } ?? "This week")
                .font(.caption.weight(.bold)).foregroundStyle(Color.ppSecondary)
            Text(headline)
                .font(.system(.title3, design: .rounded, weight: .heavy)).foregroundStyle(Color.ppInk)
                .lineLimit(3).minimumScaleFactor(0.8)
            Spacer(minLength: 0)
            if snapshot.dinners > 0 {
                Text(progress).font(.caption.weight(.semibold)).foregroundStyle(Color.ppInk)
                Gauge(value: Double(snapshot.cooked), in: 0...Double(max(snapshot.dinners, 1))) { EmptyView() }
                    .gaugeStyle(.linearCapacity).tint(Color.ppMeter)
            }
        }
    }

    private var shoppingColumn: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Shopping").font(.caption.weight(.bold)).foregroundStyle(Color.ppSecondary)
            if snapshot.items.isEmpty {
                Text("Nothing to buy").font(.headline).foregroundStyle(Color.ppInk)
            } else {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(snapshot.inCart)").font(.system(.largeTitle, design: .rounded, weight: .black)).foregroundStyle(Color.ppInk)
                    Text("of \(snapshot.items.count)").font(.subheadline.weight(.bold)).foregroundStyle(Color.ppSecondary)
                }
                if let next = snapshot.items.first(where: { !$0.checked }) {
                    Text("Next: \(next.name)").font(.caption).foregroundStyle(Color.ppInk).lineLimit(2)
                } else {
                    Text("Everything’s in the cart").font(.caption).foregroundStyle(Color.ppInk)
                }
            }
        }
    }
}

// MARK: Lock Screen cart count

struct ShoppingCountActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ShoppingActivityAttributes.self) { context in
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("\(context.state.inCart)").font(.system(size: 40, weight: .black, design: .rounded))
                        Text("of \(context.state.total) in your cart").font(.headline)
                    }
                    Text(context.state.next.map { "Next: \($0)" } ?? "Everything’s in your cart")
                        .font(.subheadline).lineLimit(1)
                }
                Spacer(minLength: 0)
                Image(systemName: "cart.fill").font(.title)
            }
            .foregroundStyle(Color.ppInk)
            .padding(16)
            .activityBackgroundTint(Color.ppHighlight)
            .widgetURL(URL(string: "pantryplan://shop"))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label("\(context.state.inCart) of \(context.state.total)", systemImage: "cart.fill").font(.headline)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 6) {
                        Gauge(value: Double(context.state.inCart), in: 0...Double(max(context.state.total, 1))) { EmptyView() }
                            .gaugeStyle(.linearCapacity).tint(Color(red: 1, green: 0.78, blue: 0.24))
                        Text(context.state.next.map { "Next: \($0)" } ?? "Everything’s in your cart").font(.subheadline)
                    }
                }
            } compactLeading: {
                Image(systemName: "cart.fill")
            } compactTrailing: {
                Text("\(context.state.inCart)/\(context.state.total)").monospacedDigit()
            } minimal: {
                Text("\(context.state.inCart)").monospacedDigit()
            }
            .widgetURL(URL(string: "pantryplan://shop"))
        }
    }
}
