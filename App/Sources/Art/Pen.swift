import SwiftUI

// A small drawing pen in the style of a 2D canvas, on top of GraphicsContext.
//
// Everything in Art/ is drawn through this type, in plain imperative code with
// unlabelled arguments. That is deliberate: tools/preview can read those files
// and draw them on Linux, so the art can be checked without a Mac.

let pi: CGFloat = .pi
let tau: CGFloat = .pi * 2

enum Shade {
    case flat(Color)
    case line(CGPoint, CGPoint, [Gradient.Stop])
    case round(CGPoint, CGFloat, CGFloat, [Gradient.Stop])

    var color: Color {
        switch self {
        case .flat(let color): return color
        case .line(_, _, let stops): return stops.first?.color ?? .clear
        case .round(_, _, _, let stops): return stops.first?.color ?? .clear
        }
    }

    var shading: GraphicsContext.Shading {
        switch self {
        case .flat(let color):
            return .color(color)
        case .line(let from, let to, let stops):
            return .linearGradient(Gradient(stops: stops), startPoint: from, endPoint: to)
        case .round(let center, let inner, let outer, let stops):
            return .radialGradient(Gradient(stops: stops), center: center, startRadius: inner, endRadius: outer)
        }
    }
}

func rgba(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat) -> Shade {
    .flat(Color(.sRGB, red: Double(r / 255), green: Double(g / 255), blue: Double(b / 255), opacity: Double(clamp(a, 0, 1))))
}

func hex(_ value: Int) -> Shade {
    rgba(CGFloat((value >> 16) & 255), CGFloat((value >> 8) & 255), CGFloat(value & 255), 1)
}

func s(_ at: CGFloat, _ shade: Shade) -> Gradient.Stop {
    Gradient.Stop(color: shade.color, location: at)
}

func linear(_ x0: CGFloat, _ y0: CGFloat, _ x1: CGFloat, _ y1: CGFloat, _ stops: [Gradient.Stop]) -> Shade {
    .line(CGPoint(x: x0, y: y0), CGPoint(x: x1, y: y1), stops)
}

func radial(_ x: CGFloat, _ y: CGFloat, _ inner: CGFloat, _ outer: CGFloat, _ stops: [Gradient.Stop]) -> Shade {
    .round(CGPoint(x: x, y: y), inner, outer, stops)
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

/// Repeatable random numbers, so painted scenery looks the same every time.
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

    func pick(_ count: Int) -> Int { min(count - 1, Int(next() * CGFloat(count))) }
}

final class Pen {
    private var context: GraphicsContext
    private var saved: [GraphicsContext] = []
    private var path = Path()
    private let images: [String: Image]

    init(_ context: GraphicsContext, images: [String: Image] = [:]) {
        self.context = context
        self.images = images
    }

    // State
    func save() { saved.append(context) }
    func restore() { if let last = saved.popLast() { context = last } }
    func translate(_ x: CGFloat, _ y: CGFloat) { context.translateBy(x: x, y: y) }
    func rotate(_ angle: CGFloat) { context.rotate(by: Angle(radians: Double(angle))) }
    func scale(_ x: CGFloat, _ y: CGFloat) { context.scaleBy(x: x, y: y) }
    func alpha(_ value: CGFloat) { context.opacity *= Double(clamp(value, 0, 1)) }
    func multiply() { context.blendMode = .multiply }
    func screen() { context.blendMode = .screen }

    // Path
    func begin() { path = Path() }
    func move(_ x: CGFloat, _ y: CGFloat) { path.move(to: CGPoint(x: x, y: y)) }
    func line(_ x: CGFloat, _ y: CGFloat) { path.addLine(to: CGPoint(x: x, y: y)) }
    func quad(_ cx: CGFloat, _ cy: CGFloat, _ x: CGFloat, _ y: CGFloat) {
        path.addQuadCurve(to: CGPoint(x: x, y: y), control: CGPoint(x: cx, y: cy))
    }
    func cubic(_ ax: CGFloat, _ ay: CGFloat, _ bx: CGFloat, _ by: CGFloat, _ x: CGFloat, _ y: CGFloat) {
        path.addCurve(to: CGPoint(x: x, y: y), control1: CGPoint(x: ax, y: ay), control2: CGPoint(x: bx, y: by))
    }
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
    func ell(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat) {
        path = Path(ellipseIn: CGRect(x: x - abs(rx), y: y - abs(ry), width: abs(rx) * 2, height: abs(ry) * 2))
    }
    func ellArc(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ from: CGFloat, _ to: CGFloat) {
        begin()
        arc(x, y, rx, ry, from, to, false)
    }
    func roundRect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) {
        path = Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r)
    }

    // Paint
    func fill(_ shade: Shade) { context.fill(path, with: shade.shading) }
    func fillRect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ shade: Shade) {
        context.fill(Path(CGRect(x: x, y: y, width: w, height: h)), with: shade.shading)
    }
    func stroke(_ shade: Shade, _ width: CGFloat) {
        context.stroke(path, with: shade.shading, style: StrokeStyle(lineWidth: width))
    }
    func strokeRound(_ shade: Shade, _ width: CGFloat) {
        context.stroke(path, with: shade.shading, style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }
    func clip() { context.clip(to: path) }
    func image(_ name: String, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) {
        guard let image = images[name] else { return }
        context.draw(image, in: CGRect(x: x, y: y, width: w, height: h))
    }
}
