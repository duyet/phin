import SwiftUI

// A small drawing pen in the style of a 2D canvas, on top of GraphicsContext.
//
// Everything in Art/ is drawn through this type, in plain imperative code with
// unlabelled arguments. That is deliberate: tools/preview can read those files
// and draw them on Linux, so the art can be checked without a Mac.

let pi: CGFloat = .pi
let tau: CGFloat = .pi * 2

typealias Shade = Color

func hex(_ value: Int) -> Shade {
    Color(.sRGB, red: Double((value >> 16) & 255) / 255, green: Double((value >> 8) & 255) / 255, blue: Double(value & 255) / 255, opacity: 1)
}

// One-type versions of the maths functions. The standard ones have an overload
// for every number type, which makes long drawing formulas very slow to compile.
func sine(_ x: CGFloat) -> CGFloat { sin(x) }
func cosine(_ x: CGFloat) -> CGFloat { cos(x) }
func root(_ x: CGFloat) -> CGFloat { x.squareRoot() }
func power(_ x: CGFloat, _ y: CGFloat) -> CGFloat { pow(x, y) }
func distance(_ x: CGFloat, _ y: CGFloat) -> CGFloat { (x * x + y * y).squareRoot() }
func angleOf(_ y: CGFloat, _ x: CGFloat) -> CGFloat { atan2(y, x) }

func clamp(_ x: CGFloat, _ low: CGFloat, _ high: CGFloat) -> CGFloat { min(high, max(low, x)) }
func lerp(_ a: CGFloat, _ b: CGFloat, _ t: CGFloat) -> CGFloat { a + (b - a) * t }

/// Smooth step from 0 at `a` to 1 at `b`. `a` may be larger than `b`.
func smooth(_ a: CGFloat, _ b: CGFloat, _ x: CGFloat) -> CGFloat {
    let t = clamp((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)
}

/// Moves towards a goal at a speed that does not depend on the frame rate.
func approach(_ value: CGFloat, _ goal: CGFloat, _ speed: CGFloat, _ dt: CGFloat) -> CGFloat {
    goal + (value - goal) * exp(-speed * dt)
}

func rnd(_ low: CGFloat, _ high: CGFloat) -> CGFloat { CGFloat.random(in: low...high) }

/// Repeatable random numbers, so an engraving looks the same every time.
final class Dice {
    private var state: UInt32
    init(_ seed: Int) { state = UInt32(truncatingIfNeeded: seed) }

    func next() -> CGFloat {
        state = state &+ 0x6D2B_79F5
        var t = state
        t = (t ^ (t >> 15)) &* (t | 1)
        t ^= t &+ ((t ^ (t >> 7)) &* (t | 61))
        return CGFloat(t ^ (t >> 14)) / 4_294_967_296
    }
}

/// An engraving that is ready to be stamped, and where it goes in its own units.
struct Print {
    let image: Image
    let box: CGRect
}

final class Pen {
    private var context: GraphicsContext
    private var saved: [GraphicsContext] = []
    private var path = Path()
    private let prints: [String: Print]

    init(_ context: GraphicsContext, prints: [String: Print] = [:]) {
        self.context = context
        self.prints = prints
    }

    // State
    func save() { saved.append(context) }
    func restore() { if let last = saved.popLast() { context = last } }
    func translate(_ x: CGFloat, _ y: CGFloat) { context.translateBy(x: x, y: y) }
    func rotate(_ angle: CGFloat) { context.rotate(by: Angle(radians: Double(angle))) }
    func scale(_ x: CGFloat, _ y: CGFloat) { context.scaleBy(x: x, y: y) }
    func alpha(_ value: CGFloat) { context.opacity *= Double(clamp(value, 0, 1)) }

    /// Draws on a clear sheet that is then laid over the picture. `clear` cuts holes in the sheet.
    func layer(_ draw: (Pen) -> Void) {
        let prints = self.prints
        context.drawLayer { inner in draw(Pen(inner, prints: prints)) }
    }

    // Path
    func begin() { path = Path() }
    func move(_ x: CGFloat, _ y: CGFloat) { path.move(to: CGPoint(x: x, y: y)) }
    func line(_ x: CGFloat, _ y: CGFloat) { path.addLine(to: CGPoint(x: x, y: y)) }
    /// Adds part of an ellipse. Angles grow clockwise on screen unless `back` is true.
    func arc(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ from: CGFloat, _ to: CGFloat, _ back: Bool) {
        guard rx > 0.001, ry > 0.001 else { return }
        path.addArc(
            center: .zero, radius: 1,
            startAngle: Angle(radians: Double(from)), endAngle: Angle(radians: Double(to)),
            clockwise: back,
            transform: CGAffineTransform(a: rx, b: 0, c: 0, d: ry, tx: x, ty: y)
        )
    }
    func close() { path.closeSubpath() }

    // Whole shapes
    /// Adds an ellipse to the path.
    func oval(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat) {
        path.addEllipse(in: CGRect(x: x - abs(rx), y: y - abs(ry), width: abs(rx) * 2, height: abs(ry) * 2))
    }
    func ell(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat) {
        begin()
        oval(x, y, rx, ry)
    }
    func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) {
        path = Path(CGRect(x: x, y: y, width: w, height: h))
    }

    // Paint
    func fill(_ shade: Shade) { context.fill(path, with: .color(shade)) }
    /// Cuts the path out of the sheet, so that what lies under it shows.
    func clear() {
        var cutter = context
        cutter.blendMode = .destinationOut
        cutter.fill(path, with: .color(.black))
    }
    func stroke(_ shade: Shade, _ width: CGFloat) {
        context.stroke(path, with: .color(shade), style: StrokeStyle(lineWidth: width))
    }
    func clip() { context.clip(to: path) }

    func stamp(_ name: String) {
        guard let print = prints[name] else { return }
        context.draw(print.image, in: print.box)
    }

    /// Italic words with their baseline at `y`. Returns their width.
    @discardableResult
    func text(_ words: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ shade: Shade) -> CGFloat {
        let room = CGSize(width: 1000, height: 200)
        let resolved = context.resolve(Text(words).font(.custom(Face.italic.rawValue, fixedSize: size)).foregroundStyle(shade))
        context.draw(resolved, at: CGPoint(x: x, y: y - resolved.firstBaseline(in: room)), anchor: .topLeading)
        return resolved.measure(in: room).width
    }
}
