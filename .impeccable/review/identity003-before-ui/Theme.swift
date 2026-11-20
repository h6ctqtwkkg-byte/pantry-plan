// Design system: warm neutral canvas, borderless surfaces, one strong green accent, plain SF type.
// Radii are concentric: a surface's radius is a control's radius plus the inset between them. Badges are capsules.
import SwiftUI
import UIKit

extension Color {
    /// Light/dark pair from hex values.
    init(light: UInt32, dark: UInt32) {
        func ui(_ hex: UInt32) -> UIColor {
            UIColor(red: CGFloat((hex >> 16) & 0xff) / 255, green: CGFloat((hex >> 8) & 0xff) / 255,
                    blue: CGFloat(hex & 0xff) / 255, alpha: 1)
        }
        self.init(uiColor: UIColor { $0.userInterfaceStyle == .dark ? ui(dark) : ui(light) })
    }

    static let canvas = Color(light: 0xF6F4EE, dark: 0x111411)
    static let surface = Color(light: 0xFFFFFF, dark: 0x1B1F1B)
    static let well = Color(light: 0xEFEDE5, dark: 0x282D28)
    static let hairline = Color(light: 0xE6E3DA, dark: 0x343A33)
    /// Text field edge: at least 3:1 against both the field's fill and the surface around it.
    static let inputEdge = Color(light: 0x82867C, dark: 0x737A71)
    static let ink = Color(light: 0x1A1D19, dark: 0xF1F2EC)
    static let inkSecondary = Color(light: 0x5C6158, dark: 0xA8AEA3)
    static let brand = Color(light: 0x1A7346, dark: 0x4FD08F)
    static let onBrand = Color(light: 0xFFFFFF, dark: 0x06190F)
    static let brandTint = Color(light: 0xE1F1E7, dark: 0x17301F)
    static let danger = Color(light: 0xB3341F, dark: 0xFF9C85)
    static let dangerTint = Color(light: 0xFBE7E1, dark: 0x3A1C15)
    static let caution = Color(light: 0x7F5600, dark: 0xF4CB6B)
    static let cautionTint = Color(light: 0xFBF0D2, dark: 0x352A10)
}

enum Radius {
    static let control: CGFloat = 8
    static let surfaceInset: CGFloat = 16
    static let surface: CGFloat = control + surfaceInset
}

enum Tone {
    case neutral, brand, caution, danger

    var foreground: Color {
        switch self {
        case .neutral: return .inkSecondary
        case .brand: return .brand
        case .caution: return .caution
        case .danger: return .danger
        }
    }

    var background: Color {
        switch self {
        case .neutral: return .well
        case .brand: return .brandTint
        case .caution: return .cautionTint
        case .danger: return .dangerTint
        }
    }
}

func qtyText(_ n: Int, _ unit: IngredientUnit) -> String {
    "\(n.formatted(.number.locale(Locale(identifier: "en_US")))) \(unit.label)"
}

func dateText(_ iso: String) -> String {
    let parts = iso.split(separator: "-").compactMap { Int($0) }
    guard parts.count == 3, let d = Calendar.current.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2])) else { return iso }
    return d.formatted(date: .abbreviated, time: .omitted)
}

func dateTimeText(_ iso: String) -> String {
    let f = ISO8601DateFormatter()
    f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    let d = f.date(from: iso) ?? ISO8601DateFormatter().date(from: iso)
    return d?.formatted(date: .abbreviated, time: .shortened) ?? iso
}

/// Closes the keyboard for any field, including a search field that has no focus binding here.
@MainActor func dismissKeyboard() {
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
}

// MARK: - Surfaces and text

struct Surface<Content: View>: View {
    var padding: CGFloat = Radius.surfaceInset
    var spacing: CGFloat = 12
    var fill: Color = .surface
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: spacing) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(padding)
            .background(fill, in: RoundedRectangle(cornerRadius: Radius.surface, style: .continuous))
    }
}

struct SectionTitle: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text).font(.headline).foregroundStyle(Color.ink).accessibilityAddTraits(.isHeader)
    }
}

struct Badge: View {
    let text: String
    var tone: Tone = .neutral
    var symbol: String? = nil
    var body: some View {
        HStack(spacing: 4) {
            if let symbol { Image(systemName: symbol).imageScale(.small).accessibilityHidden(true) }
            Text(text)
        }
        .font(.caption.weight(.semibold))
        .padding(.horizontal, 8).padding(.vertical, 4)
        .foregroundStyle(tone.foreground)
        .background(tone.background, in: Capsule())
    }
}

/// Always shows where a price came from. Nothing here can read as live store data.
struct PriceSourceBadge: View {
    let mode: PriceSource
    var body: some View {
        switch mode {
        case .demo: Badge(text: "Demo prices, fictional", tone: .caution, symbol: "tag")
        case .recorded: Badge(text: "Your recorded prices", tone: .brand, symbol: "pencil.line")
        }
    }
}

struct SampleBadge: View {
    var body: some View { Badge(text: "Sample, unvalidated", tone: .neutral) }
}

struct MessageRow: View {
    let text: String
    var tone: Tone = .neutral
    var symbol = "info.circle"
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: symbol).accessibilityHidden(true)
            Text(text).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .font(.subheadline)
        .padding(12)
        .foregroundStyle(tone == .neutral ? Color.ink : tone.foreground)
        .background(tone.background, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// Reference text that stays out of the way until someone asks for it.
struct InfoDisclosure<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content
    var body: some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: 8) { content }
                .font(.footnote)
                .foregroundStyle(Color.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 6)
        } label: {
            Text(title).font(.subheadline.weight(.medium)).foregroundStyle(Color.ink)
        }
        .frame(minHeight: 44)
        .tint(Color.inkSecondary)
    }
}

struct EmptyStateView<Actions: View>: View {
    let symbol: String
    let title: String
    let message: String
    @ViewBuilder var actions: Actions
    var body: some View {
        Surface {
            Image(systemName: symbol).font(.title2).foregroundStyle(Color.brand).accessibilityHidden(true)
            Text(title).font(.title3.weight(.semibold)).foregroundStyle(Color.ink).accessibilityAddTraits(.isHeader)
            Text(message).font(.subheadline).foregroundStyle(Color.inkSecondary).fixedSize(horizontal: false, vertical: true)
            actions
        }
    }
}

/// Lays children side by side, stacking them at accessibility text sizes.
struct AdaptiveStack<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    var spacing: CGFloat = 12
    var alignment: VerticalAlignment = .center
    @ViewBuilder var content: Content
    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: spacing))
            : AnyLayout(HStackLayout(alignment: alignment, spacing: spacing))
        layout { content }
    }
}

// MARK: - Buttons

/// Pressed scale of 0.96 over 150 ms, only for enabled buttons with reduced motion off.
private struct PressEffect: ViewModifier {
    let pressed: Bool
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func body(content: Content) -> some View {
        let active = isEnabled && !reduceMotion
        content
            .scaleEffect(pressed && active ? 0.96 : 1)
            .animation(active ? .easeOut(duration: 0.15) : nil, value: pressed)
    }
}

private struct PrimaryLabel: View {
    let configuration: ButtonStyle.Configuration
    @Environment(\.isEnabled) private var isEnabled
    var body: some View {
        configuration.label
            .font(.headline)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: 50)
            .padding(.horizontal, 14)
            .background(isEnabled ? Color.brand : Color.well, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
            .foregroundStyle(isEnabled ? Color.onBrand : Color.inkSecondary)
            .modifier(PressEffect(pressed: configuration.isPressed))
    }
}

private struct SecondaryLabel: View {
    let configuration: ButtonStyle.Configuration
    @Environment(\.isEnabled) private var isEnabled
    var body: some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: 44)
            .padding(.horizontal, 12)
            .background(Color.well, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
            .foregroundStyle(isEnabled ? Color.brand : Color.inkSecondary)
            .modifier(PressEffect(pressed: configuration.isPressed))
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { PrimaryLabel(configuration: configuration) }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { SecondaryLabel(configuration: configuration) }
}

extension View {
    /// A custom text field: visible edge, no border on the surface around it.
    func inputField(invalid: Bool = false) -> some View {
        background(Color.canvas, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
                .strokeBorder(invalid ? Color.danger : Color.inputEdge, lineWidth: 1))
    }

    func screenBackground() -> some View {
        scrollContentBackground(.hidden).background(Color.canvas.ignoresSafeArea())
    }
}
