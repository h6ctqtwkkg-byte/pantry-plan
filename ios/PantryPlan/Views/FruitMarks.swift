// Small fruit marks, drawn natively so they stay sharp at any size. Each fruit keeps one role:
// citrus = money, pear = household, apple = pantry, berry = dinners and the app's identity.
// They mark sections and are decorative to VoiceOver: labeled text and controls carry the meaning.
import SwiftUI

enum Fruit { case citrus, berry, apple, pear }

struct FruitMark: View {
    let fruit: Fruit
    var size: CGFloat = 28
    @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 1

    var body: some View {
        let side = size * min(scale, 1.8)
        Canvas { context, canvas in
            context.scaleBy(x: canvas.width / 32, y: canvas.height / 32)
            FruitArt.draw(fruit, in: &context)
        }
        .frame(width: side, height: side)
        .accessibilityHidden(true)
    }
}

/// The citrus and berry pair beside the Plan title.
struct FruitPair: View {
    var size: CGFloat = 28
    var body: some View {
        HStack(spacing: -size * 0.24) {
            FruitMark(fruit: .citrus, size: size)
            FruitMark(fruit: .berry, size: size)
        }
    }
}

private enum FruitArt {
    /// Plum leaves and crowns: the app has no green, by the owner's choice (November 9).
    static let leaf = Color(red: 0x7B / 255, green: 0x3F / 255, blue: 0x8C / 255)
    static let stem = Color(red: 0.420, green: 0.267, blue: 0.137)

    static func draw(_ fruit: Fruit, in c: inout GraphicsContext) {
        switch fruit {
        case .citrus:
            c.fill(Path(ellipseIn: CGRect(x: 2, y: 2, width: 28, height: 28)), with: .color(hex(0xF08A12)))
            c.fill(Path(ellipseIn: CGRect(x: 4.6, y: 4.6, width: 22.8, height: 22.8)), with: .color(hex(0xFFF0CF)))
            c.fill(citrusWedges, with: .color(hex(0xF9A825)))
        case .berry:
            c.fill(berryBody, with: .color(hex(0xD81E4A)))
            for (x, y) in [(11.0, 15.0), (16, 14.5), (21, 15), (13.5, 20), (18.5, 20), (16, 25)] {
                c.fill(Path(ellipseIn: CGRect(x: x - 1, y: y - 1.5, width: 2, height: 3)), with: .color(hex(0xFFD978)))
            }
            c.fill(berryCrown, with: .color(leaf))
        case .apple:
            c.fill(appleBody, with: .color(hex(0xD92F3A)))
            c.stroke(appleStem, with: .color(stem), style: StrokeStyle(lineWidth: 2, lineCap: .round))
            c.fill(appleLeaf, with: .color(leaf))
        case .pear:
            c.fill(pearBody, with: .color(hex(0xE3AE2F)))
            c.stroke(pearStem, with: .color(stem), style: StrokeStyle(lineWidth: 2, lineCap: .round))
            c.fill(pearLeaf, with: .color(leaf))
        }
    }

    private static func hex(_ v: UInt32) -> Color {
        Color(red: Double((v >> 16) & 0xff) / 255, green: Double((v >> 8) & 0xff) / 255, blue: Double(v & 0xff) / 255)
    }

    static let citrusWedges = Path { p in
        let center = CGPoint(x: 16, y: 16)
        let radius: CGFloat = 9.8
        for k in 0..<8 {
            let start = Angle.degrees(Double(k) * 45 - 90 + 4)
            let end = Angle.degrees(Double(k + 1) * 45 - 90 - 4)
            let middle = (start.radians + end.radians) / 2
            p.move(to: CGPoint(x: center.x + 1.2 * cos(middle), y: center.y + 1.2 * sin(middle)))
            p.addLine(to: CGPoint(x: center.x + radius * cos(start.radians), y: center.y + radius * sin(start.radians)))
            p.addArc(center: center, radius: radius, startAngle: start, endAngle: end, clockwise: false)
            p.closeSubpath()
        }
    }

    static let berryBody = Path { p in
        p.move(to: .init(x: 16.0, y: 30.5))
        p.addCurve(to: .init(x: 4.5, y: 14.6), control1: .init(x: 10.5, y: 27.5), control2: .init(x: 4.5, y: 20.8))
        p.addCurve(to: .init(x: 11.4, y: 9.0), control1: .init(x: 4.5, y: 10.4), control2: .init(x: 7.8, y: 8.6))
        p.addCurve(to: .init(x: 16.0, y: 10.0), control1: .init(x: 13.3, y: 9.2), control2: .init(x: 14.7, y: 10.0))
        p.addCurve(to: .init(x: 20.6, y: 9.0), control1: .init(x: 17.3, y: 10.0), control2: .init(x: 18.7, y: 9.2))
        p.addCurve(to: .init(x: 27.5, y: 14.6), control1: .init(x: 24.2, y: 8.6), control2: .init(x: 27.5, y: 10.4))
        p.addCurve(to: .init(x: 16.0, y: 30.5), control1: .init(x: 27.5, y: 20.8), control2: .init(x: 21.5, y: 27.5))
        p.closeSubpath()
    }
    static let berryCrown = Path { p in
        p.move(to: .init(x: 16.0, y: 11.5))
        p.addLine(to: .init(x: 12.8, y: 13.4))
        p.addLine(to: .init(x: 12.2, y: 10.2))
        p.addLine(to: .init(x: 8.0, y: 10.4))
        p.addLine(to: .init(x: 10.6, y: 7.3))
        p.addLine(to: .init(x: 9.0, y: 3.9))
        p.addLine(to: .init(x: 12.9, y: 5.0))
        p.addLine(to: .init(x: 16.0, y: 1.5))
        p.addLine(to: .init(x: 19.1, y: 4.5))
        p.addLine(to: .init(x: 23.0, y: 3.4))
        p.addLine(to: .init(x: 21.4, y: 6.8))
        p.addLine(to: .init(x: 24.0, y: 9.9))
        p.addLine(to: .init(x: 19.8, y: 9.7))
        p.addLine(to: .init(x: 19.2, y: 12.9))
        p.closeSubpath()
    }
    static let appleBody = Path { p in
        p.move(to: .init(x: 16.0, y: 11.0))
        p.addCurve(to: .init(x: 8.5, y: 9.8), control1: .init(x: 13.8, y: 9.2), control2: .init(x: 11.0, y: 8.6))
        p.addCurve(to: .init(x: 4.9, y: 20.0), control1: .init(x: 4.8, y: 11.6), control2: .init(x: 3.7, y: 15.7))
        p.addCurve(to: .init(x: 12.5, y: 29.5), control1: .init(x: 6.2, y: 24.8), control2: .init(x: 9.2, y: 29.5))
        p.addCurve(to: .init(x: 16.0, y: 28.6), control1: .init(x: 14.0, y: 29.5), control2: .init(x: 14.8, y: 28.6))
        p.addCurve(to: .init(x: 19.5, y: 29.5), control1: .init(x: 17.2, y: 28.6), control2: .init(x: 18.0, y: 29.5))
        p.addCurve(to: .init(x: 27.1, y: 20.0), control1: .init(x: 22.8, y: 29.5), control2: .init(x: 25.8, y: 24.8))
        p.addCurve(to: .init(x: 23.5, y: 9.8), control1: .init(x: 28.3, y: 15.7), control2: .init(x: 27.2, y: 11.6))
        p.addCurve(to: .init(x: 16.0, y: 11.0), control1: .init(x: 21.0, y: 8.6), control2: .init(x: 18.2, y: 9.2))
        p.closeSubpath()
    }
    static let appleStem = Path { p in
        p.move(to: .init(x: 16.0, y: 11.0))
        p.addCurve(to: .init(x: 17.7, y: 4.0), control1: .init(x: 15.8, y: 8.2), control2: .init(x: 16.3, y: 6.0))
    }
    static let appleLeaf = Path { p in
        p.move(to: .init(x: 18.2, y: 7.6))
        p.addCurve(to: .init(x: 26.0, y: 2.3), control1: .init(x: 19.2, y: 4.0), control2: .init(x: 22.0, y: 2.1))
        p.addCurve(to: .init(x: 18.2, y: 7.6), control1: .init(x: 25.8, y: 6.3), control2: .init(x: 22.5, y: 8.9))
        p.closeSubpath()
    }
    static let pearBody = Path { p in
        p.move(to: .init(x: 16.0, y: 8.5))
        p.addCurve(to: .init(x: 11.1, y: 13.2), control1: .init(x: 13.0, y: 8.5), control2: .init(x: 11.5, y: 10.5))
        p.addCurve(to: .init(x: 7.6, y: 19.4), control1: .init(x: 10.7, y: 15.6), control2: .init(x: 8.9, y: 17.0))
        p.addCurve(to: .init(x: 16.0, y: 30.0), control1: .init(x: 5.4, y: 23.7), control2: .init(x: 8.0, y: 30.0))
        p.addCurve(to: .init(x: 24.4, y: 19.4), control1: .init(x: 24.0, y: 30.0), control2: .init(x: 26.6, y: 23.7))
        p.addCurve(to: .init(x: 20.9, y: 13.2), control1: .init(x: 23.1, y: 17.0), control2: .init(x: 21.3, y: 15.6))
        p.addCurve(to: .init(x: 16.0, y: 8.5), control1: .init(x: 20.5, y: 10.5), control2: .init(x: 19.0, y: 8.5))
        p.closeSubpath()
    }
    static let pearStem = Path { p in
        p.move(to: .init(x: 16.0, y: 9.0))
        p.addCurve(to: .init(x: 17.5, y: 3.0), control1: .init(x: 15.9, y: 6.7), control2: .init(x: 16.3, y: 4.8))
    }
    static let pearLeaf = Path { p in
        p.move(to: .init(x: 18.0, y: 6.2))
        p.addCurve(to: .init(x: 24.5, y: 2.5), control1: .init(x: 19.1, y: 3.5), control2: .init(x: 21.4, y: 2.2))
        p.addCurve(to: .init(x: 18.0, y: 6.2), control1: .init(x: 24.2, y: 5.6), control2: .init(x: 21.5, y: 7.5))
        p.closeSubpath()
    }
}
