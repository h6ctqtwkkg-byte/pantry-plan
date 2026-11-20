// Ink and Saffron: warm paper neutrals, ink actions, a saffron highlight and color-blocked dinners.
// SF Rounded headings over the system body face. Flat rows and hairlines; regions are not boxed.
import SwiftUI
import UIKit

extension Color {
    /// Light/dark pair from hex values, with optional stronger values for the Increase Contrast setting.
    init(light: UInt32, dark: UInt32, contrastLight: UInt32? = nil, contrastDark: UInt32? = nil) {
        func ui(_ hex: UInt32) -> UIColor {
            UIColor(red: CGFloat((hex >> 16) & 0xff) / 255, green: CGFloat((hex >> 8) & 0xff) / 255,
                    blue: CGFloat(hex & 0xff) / 255, alpha: 1)
        }
        self.init(uiColor: UIColor { traits in
            let high = traits.accessibilityContrast == .high
            if traits.userInterfaceStyle == .dark { return ui(high ? (contrastDark ?? dark) : dark) }
            return ui(high ? (contrastLight ?? light) : light)
        })
    }

    // Ink and Saffron (November 19, from the palette study): actions are plain ink, so lightness
    // carries them and they can never be mistaken for the error red; saffron is a highlight that
    // never carries meaning alone; the dinner colors are the only other hues. No green (owner).
    // Checked pairs: action fill 17.4:1 light / 16.9:1 dark, secondary text 7.0:1 on cards,
    // checkbox edge 4.3:1, meters at least 6:1, and every pair passes with Increase Contrast.
    static let canvas = Color(light: 0xFFFDF8, dark: 0x121110)
    /// Grouped regions, tiles and the disabled primary button.
    static let surface = Color(light: 0xF4F1EA, dark: 0x1F1D1A)
    static let hairline = Color(light: 0xDEDAD0, dark: 0x3A3732, contrastLight: 0x8A857C, contrastDark: 0x9A958C)
    static let inputEdge = Color(light: 0x75706A, dark: 0x8C877F, contrastLight: 0x4F4B45, contrastDark: 0xC8C2B8)
    /// Text and headings. Headings take weight and size, not a second color.
    static let ink = Color(light: 0x1B1A17, dark: 0xF5F2EC, contrastLight: 0x000000, contrastDark: 0xFFFFFF)
    static let inkSecondary = Color(light: 0x55514A, dark: 0xBEB8AD, contrastLight: 0x3A3630, contrastDark: 0xE2DDD4)
    /// Interactive text, icons, checkmarks and sheet tint: ink, recognized by shape and label.
    static let action = Color(light: 0x1B1A17, dark: 0xF5F2EC, contrastLight: 0x000000, contrastDark: 0xFFFFFF)
    /// Filled primary actions and selected states, under `onAction` text.
    static let actionFill = Color(light: 0x1B1A17, dark: 0xF5F2EC, contrastLight: 0x000000, contrastDark: 0xFFFFFF)
    /// Text and icons on `actionFill`.
    static let onAction = Color(light: 0xFFFFFF, dark: 0x121110)
    /// Tinted secondary buttons, readable on both canvas and surface.
    static let actionSoft = Color(light: 0xE9E4D8, dark: 0x2C2925)
    /// Saffron highlight card (the cost card) under ink text, with its meter.
    static let highlight = Color(light: 0xFFE596, dark: 0x2B2410)
    static let highlightTrack = Color(light: 0xE8CB72, dark: 0x4F4425, contrastLight: 0xD9B95A)
    static let highlightMeter = Color(light: 0x1B1A17, dark: 0xFFC83D, contrastLight: 0x000000, contrastDark: 0xFFD666)
    /// Progress fills and their track. The track is not the hairline, so Increase Contrast keeps 3:1.
    static let progress = Color(light: 0x1B1A17, dark: 0xFFC83D, contrastLight: 0x000000, contrastDark: 0xFFD666)
    static let progressTrack = Color(light: 0xE4E0D7, dark: 0x3A3732)
    /// Switches: ink in light mode, saffron in dark so the white knob still reads against the track.
    static let toggleOn = Color(light: 0x1B1A17, dark: 0xC99A1E)
    static let danger = Color(light: 0xC0261A, dark: 0xFF8A80)
    static let dangerTint = Color(light: 0xFCEAE7, dark: 0x3A1814)
    static let caution = Color(light: 0x7A4A00, dark: 0xFFD36B)
    static let cautionTint = Color(light: 0xFFF3D6, dark: 0x342810)
    /// Good-status badges (recorded prices): a neutral tint, never green.
    static let goodTint = Color(light: 0xF4F1EA, dark: 0x26231F)
}

enum Tone {
    case neutral, good, caution, danger

    var foreground: Color {
        switch self {
        case .neutral: return .inkSecondary
        // The accent is reserved for actions, so good news reads in plain ink; the words carry it.
        case .good: return .ink
        case .caution: return .caution
        case .danger: return .danger
        }
    }

    var background: Color {
        switch self {
        case .neutral: return .surface
        case .good: return .goodTint
        case .caution: return .cautionTint
        case .danger: return .dangerTint
        }
    }
}

extension Font {
    static func rounded(_ style: Font.TextStyle, weight: Font.Weight = .bold) -> Font {
        .system(style, design: .rounded, weight: weight)
    }
}

/// Native large and inline titles in SF Rounded, keeping the system's collapse behavior.
@MainActor func configureNavigationTitles() {
    func rounded(_ style: UIFont.TextStyle, weight: UIFont.Weight) -> UIFont {
        let base = UIFont.preferredFont(forTextStyle: style)
        let weighted = UIFont.systemFont(ofSize: base.pointSize, weight: weight)
        let descriptor = weighted.fontDescriptor.withDesign(.rounded) ?? weighted.fontDescriptor
        return UIFont(descriptor: descriptor, size: base.pointSize)
    }
    let appearance = UINavigationBar.appearance()
    appearance.largeTitleTextAttributes = [.font: rounded(.largeTitle, weight: .bold)]
    appearance.titleTextAttributes = [.font: rounded(.headline, weight: .semibold)]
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

/// Field prompt with readable contrast. The system's default placeholder color is too pale on these grounds.
func fieldPrompt(_ text: String) -> Text {
    Text(text).foregroundStyle(Color.inkSecondary)
}

/// Closes the keyboard for any field, including a search field that has no focus binding here.
@MainActor func dismissKeyboard() {
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
}

// MARK: - Regions

/// A full-width neutral region for a detail screen's summary.
struct SummaryField<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 12) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color.surface)
    }
}

/// An unboxed group with screen margins.
struct FlatSection<Content: View>: View {
    var spacing: CGFloat = 8
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: spacing) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
    }
}

struct SectionTitle: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text).font(.rounded(.title3)).foregroundStyle(Color.ink).accessibilityAddTraits(.isHeader)
    }
}

// MARK: - Grocery counter: paper sheets, aisle labels, numbered discs

/// A calm paper sheet holding one list: warm surface, continuous corners, inset from the screen edge.
/// Rows inside set their own 14-point side padding and are separated by `PaperDivider`.
struct PaperList<Content: View>: View {
    @ViewBuilder var content: Content
    /// The sheet is a quiet tonal shift; with Increase Contrast it also gets a visible edge.
    @Environment(\.colorSchemeContrast) private var contrast
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        VStack(alignment: .leading, spacing: 0) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.surface, in: shape)
            .overlay {
                if contrast == .increased { shape.strokeBorder(Color.inputEdge, lineWidth: 1) }
            }
            .padding(.horizontal, 16)
    }
}

struct PaperDivider: View {
    var inset: CGFloat = 14
    var body: some View { RowDivider().padding(.leading, inset) }
}

/// A small aisle-sign label for a group inside or above a paper sheet. Quieter than `SectionTitle`,
/// so a screen keeps one bold heading. An optional fruit mark carries the subject for wayfinding.
struct ShelfLabel: View {
    let text: String
    var fruit: Fruit? = nil
    init(_ text: String, fruit: Fruit? = nil) {
        self.text = text
        self.fruit = fruit
    }
    var body: some View {
        HStack(spacing: 8) {
            if let fruit { FruitMark(fruit: fruit, size: 22) }
            Text(text).font(.subheadline.weight(.semibold)).foregroundStyle(Color.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// A dinner or step number in a soft disc that grows with the text.
struct NumberDisc: View {
    let number: Int
    /// Canvas on surface rows; surface on the canvas.
    var fill: Color = .surface
    @ScaledMetric(relativeTo: .body) private var side: CGFloat = 32
    var body: some View {
        Text("\(number)")
            .font(.rounded(.body, weight: .bold)).monospacedDigit()
            .foregroundStyle(Color.action)
            .frame(minWidth: side, minHeight: side)
            .background(fill, in: Circle())
    }
}

/// A row label for paper lists: a fruit mark or SF Symbol, a title, an optional detail line and,
/// for pushes, a chevron. Destructive rows use the danger pair for both symbol and text.
struct PaperRowLabel: View {
    let title: String
    var detail: String? = nil
    var fruit: Fruit? = nil
    var symbol: String? = nil
    var chevron = false
    var destructive = false

    var body: some View {
        HStack(spacing: 12) {
            Group {
                if let fruit {
                    FruitMark(fruit: fruit, size: 26)
                } else if let symbol {
                    // Quiet gray icons: the accent stays the color of primary actions and checkmarks.
                    Image(systemName: symbol).font(.body.weight(.semibold))
                        .foregroundStyle(destructive ? Color.danger : Color.inkSecondary)
                }
            }
            .frame(minWidth: 28)
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.body.weight(.semibold))
                    .foregroundStyle(destructive ? Color.danger : Color.ink)
                if let detail {
                    Text(detail).font(.subheadline).foregroundStyle(Color.inkSecondary)
                }
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if chevron {
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.inkSecondary).accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

struct RowDivider: View {
    var body: some View {
        Rectangle().fill(Color.hairline).frame(height: 1).accessibilityHidden(true)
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

func priceSourceText(_ mode: PriceSource) -> String {
    switch mode {
    case .demo: return "Demo prices, fictional"
    case .recorded: return "Your recorded prices"
    }
}

/// Always shows where a price came from. Nothing here can read as live store data.
struct PriceSourceBadge: View {
    let mode: PriceSource
    var body: some View {
        Badge(text: priceSourceText(mode), tone: mode == .demo ? .caution : .good, symbol: mode == .demo ? "tag" : "pencil.line")
    }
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
        .background(tone.background, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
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
    let fruit: Fruit
    let title: String
    let message: String
    @ViewBuilder var actions: Actions
    var body: some View {
        FlatSection(spacing: 10) {
            FruitMark(fruit: fruit, size: 40)
            Text(title).font(.rounded(.title3)).foregroundStyle(Color.ink).accessibilityAddTraits(.isHeader)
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
            .frame(maxWidth: .infinity, minHeight: 48)
            .padding(.horizontal, 14)
            .background(isEnabled ? Color.actionFill : Color.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .foregroundStyle(isEnabled ? Color.onAction : Color.inkSecondary)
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
            .background(Color.actionSoft, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .foregroundStyle(isEnabled ? Color.action : Color.inkSecondary)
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
    /// A custom text field: visible edge, with nothing boxed around it.
    func inputField(invalid: Bool = false) -> some View {
        background(Color.canvas, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(invalid ? Color.danger : Color.inputEdge, lineWidth: 1))
    }

    /// Sheets get the tint directly; a presentation may not inherit it from the screen beneath.
    func presentedTint() -> some View { tint(Color.action) }

    func screenBackground() -> some View {
        scrollContentBackground(.hidden).background(Color.canvas.ignoresSafeArea())
    }
}
