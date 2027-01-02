import PhinCore
import SwiftUI

/// The colours of the art, for words and controls.
enum Theme {
    static let paper = Color("Paper")
    static let ink = dark
    static let light = chalk
    static let milk = hex(0xEFC85C)
    static let leaf = hex(0x7FAE8F)
    static let copper = hex(0x9C3412)
    static let grid = gridLine
    /// For what cannot be chosen yet.
    static let soft = hex(0x5D4A3E)
    /// Width of rules and frames.
    static let rule: CGFloat = 1.3
}

enum Links {
    static let privacy = URL(string: "https://phin.duyet.net/privacy")!
    static let support = URL(string: "https://phin.duyet.net/support")!
}

/// Old Standard: bold for names and buttons, regular for what to do, italic for
/// what a thing is. Never smaller than 15 points.
enum Face: String {
    case regular = "OldStandardTT-Regular"
    case italic = "OldStandardTT-Italic"
    case bold = "OldStandardTT-Bold"
}

extension EnvironmentValues {
    @Entry var typeScale: CGFloat = 1
    @Entry var words = Words(.english)
}

private struct Typeset: ViewModifier {
    @Environment(\.typeScale) private var typeScale
    let face: Face
    let size: CGFloat
    let grows: Bool
    let leading: CGFloat

    func body(content: Content) -> some View {
        let points = size * typeScale
        content.font(
            grows
                ? Font.custom(face.rawValue, size: points, relativeTo: .body)
                : Font.custom(face.rawValue, fixedSize: points)
        )
        .lineSpacing(points * leading)
    }
}

extension View {
    /// `grows` follows the text size that the player chose in Settings. `leading` is the
    /// space between lines, as a share of the size.
    func typeset(_ face: Face, _ size: CGFloat, grows: Bool = true, leading: CGFloat = 0.24) -> some View {
        modifier(Typeset(face: face, size: size, grows: grows, leading: leading))
    }

    /// Paper with a hard edge.
    func paperFrame(_ fill: Color = Theme.paper) -> some View {
        background(fill).overlay { Rectangle().strokeBorder(Theme.ink, lineWidth: Theme.rule) }
    }
}

struct Rule: View {
    var color = Theme.ink

    var body: some View {
        color.frame(height: Theme.rule).accessibilityHidden(true)
    }
}

/// Squared paper.
struct GridPaper: View {
    var step: CGFloat = 14

    var body: some View {
        Canvas { context, size in
            var path = Path()
            for x in stride(from: step, to: size.width, by: step) {
                path.move(to: CGPoint(x: x, y: 0))
                path.addLine(to: CGPoint(x: x, y: size.height))
            }
            for y in stride(from: step, to: size.height, by: step) {
                path.move(to: CGPoint(x: 0, y: y))
                path.addLine(to: CGPoint(x: size.width, y: y))
            }
            context.stroke(path, with: .color(Theme.grid), lineWidth: 0.7)
        }
        .accessibilityHidden(true)
    }
}

/// A small engraving that stays sharp at any size, such as an icon or a jar.
struct Engraved: View {
    @Environment(\.typeScale) private var typeScale
    let width: CGFloat
    let height: CGFloat
    /// Size of the drawing. Smaller drawings get fewer lines.
    var size: CGFloat = 1
    var shade = Theme.ink
    let draw: (Ink) -> Void

    var body: some View {
        Canvas { context, area in
            #if DEBUG
            let start = Meter.now
            defer { Meter.shared.drewIcon(since: start) }
            #endif
            let ink = Ink(11, size)
            draw(ink)
            context.translateBy(x: area.width / 2, y: area.height / 2)
            context.scaleBy(x: typeScale, y: typeScale)
            var lines = Path()
            for shape in ink.shapes {
                lines.addLines(shape.map { CGPoint(x: $0.x, y: $0.y) })
                lines.closeSubpath()
            }
            var dots = Path()
            for blot in ink.blots {
                dots.addEllipse(in: CGRect(x: blot.x - blot.r, y: blot.y - blot.r, width: blot.r * 2, height: blot.r * 2))
            }
            context.fill(lines, with: .color(shade))
            context.fill(dots, with: .color(shade))
        }
        .frame(width: width * typeScale, height: height * typeScale)
        .accessibilityHidden(true)
    }
}

/// Black for the main thing to do, an outline for the other.
struct BlockButtonStyle: ButtonStyle {
    @Environment(\.typeScale) private var typeScale
    @Environment(\.isEnabled) private var isEnabled
    var solid = true

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        configuration.label
            .typeset(.bold, 20)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .foregroundStyle(solid != pressed ? Theme.light : Theme.ink)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 50 * typeScale)
            .paperFrame(solid != pressed ? Theme.ink : Theme.paper)
            .opacity(isEnabled ? 1 : 0.5)
            .contentShape(Rectangle())
    }
}

/// A row of blocks to choose one from.
struct BlockPicker<Value: Hashable>: View {
    @Environment(\.typeScale) private var typeScale
    let label: String
    let options: [(value: Value, name: String)]
    @Binding var choice: Value

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.value) { option in
                let chosen = choice == option.value
                Button { choice = option.value } label: {
                    Text(option.name)
                        .typeset(chosen ? .bold : .regular, 19)
                        .foregroundStyle(chosen ? Theme.light : Theme.ink)
                        .frame(maxWidth: .infinity, minHeight: 44 * typeScale)
                        .paperFrame(chosen ? Theme.ink : Theme.paper)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(chosen ? .isSelected : [])
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(label)
    }
}

/// An engraved mark with room round it for a finger.
struct MarkLabel: View {
    var shade = Theme.ink
    let draw: (Ink) -> Void

    var body: some View {
        Engraved(width: 46, height: 46, shade: shade, draw: draw)
            .contentShape(Rectangle())
    }
}

/// Compass stars: earned ones have a dark side, the others are outlines.
struct Stars: View {
    @Environment(\.typeScale) private var typeScale
    @Environment(\.words) private var say
    let count: Int
    var radius: CGFloat = 7.5

    var body: some View {
        HStack(spacing: radius * 0.7 * typeScale) {
            ForEach(0..<3, id: \.self) { index in
                Engraved(width: radius * 2.1, height: radius * 2.1) { etchStar($0, radius, index < count) }
            }
        }
        .accessibilityElement()
        .accessibilityLabel(say("%1 of 3 stars", "\(count)"))
    }
}

/// The mark of a perfect cup: a star on a round of yellow.
struct GoldSeal: View {
    @Environment(\.typeScale) private var typeScale
    @Environment(\.words) private var say
    var radius: CGFloat = 11

    var body: some View {
        ZStack {
            Circle().fill(Theme.milk)
            Circle().strokeBorder(Theme.ink, lineWidth: Theme.rule)
            Engraved(width: radius * 1.3, height: radius * 1.3) { etchStar($0, radius * 0.6, true) }
        }
        .frame(width: radius * 2 * typeScale, height: radius * 2 * typeScale)
        .accessibilityElement()
        .accessibilityLabel(say("Gold seal"))
    }
}
