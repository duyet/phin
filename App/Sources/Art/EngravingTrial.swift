#if DEBUG
import PhinCore
import SwiftUI

// Fills every engraving in three ways, one after the other on one core, and writes down the
// time of each. Only for -compareEngraving. Delete what loses once the numbers are in.

func compareEngraving(_ list: [Etching], density: CGFloat) async {
    await Task.detached(priority: .userInitiated) {
        var lines = 0.0, each = 0.0, one = 0.0, sweep = 0.0
        var off = 0, pixels = 0, far = 0, worst = 0
        var slow: [(time: Double, words: String)] = []
        for (index, etching) in list.enumerated() {
            var ink = Ink(0, 1)
            lines += quickest {
                ink = Ink(101 + index * 7, etching.s)
                etch(ink, etching.name)
            }
            guard let a = sheet(etching, density), let b = sheet(etching, density), let c = sheet(etching, density) else { continue }
            let tint = CGColor(red: 35 / 255, green: 23 / 255, blue: 18 / 255, alpha: 1)
            let eachTime = quickest(a) { fillEach($0, ink, tint) }
            let oneTime = quickest(b) { fillOne($0, ink, tint) }
            let sweepTime = quickest(c) { fillBySweep($0, ink, etching, density) }
            each += eachTime
            one += oneTime
            sweep += sweepTime
            slow.append((eachTime, String(format: "%@ %.1f/%.1f/%.1f", etching.name, eachTime, oneTime, sweepTime)))

            guard let old = a.data, let new = c.data else { continue }
            let count = a.bytesPerRow * a.height
            for at in stride(from: 3, to: count, by: 4) {
                let gap = abs(Int(old.load(fromByteOffset: at, as: UInt8.self)) - Int(new.load(fromByteOffset: at, as: UInt8.self)))
                off += gap
                if gap > 32 { far += 1 }
                worst = max(worst, gap)
            }
            pixels += a.width * a.height
        }
        Meter.note(String(
            format: "filling on one core: shape by shape %.1f ms, one path %.1f ms, sweep %.1f ms; lines %.1f ms; %.1f million pixels",
            each, one, sweep, lines, Double(pixels) / 1e6
        ))
        let names = slow.sorted { $0.time > $1.time }.prefix(6).map { $0.words }.joined(separator: ", ")
        Meter.note("filling, slowest: \(names)")
        Meter.note(String(
            format: "sweep against shape by shape: %.2f of 255 apart on average, %.3f%% of pixels over 32, worst %d",
            Double(off) / Double(max(1, pixels)), Double(far) / Double(max(1, pixels)) * 100, worst
        ))
    }.value
}

private func quickest(_ work: () -> Void) -> Double {
    (0..<3).map { _ in
        let start = Meter.now
        work()
        return Meter.ms(since: start)
    }.min() ?? 0
}

/// Times a fill on clean paper each time.
private func quickest(_ context: CGContext, _ work: (CGContext) -> Void) -> Double {
    (0..<3).map { _ in
        if let data = context.data { memset(data, 0, context.bytesPerRow * context.height) }
        let start = Meter.now
        work(context)
        return Meter.ms(since: start)
    }.min() ?? 0
}

private func sheet(_ etching: Etching, _ density: CGFloat) -> CGContext? {
    let pixels = etching.s * density
    let width = Int((etching.w * pixels).rounded(.up))
    let height = Int((etching.h * pixels).rounded(.up))
    guard let space = CGColorSpace(name: CGColorSpace.sRGB), let context = CGContext(
        data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
        space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return nil }
    context.translateBy(x: 0, y: CGFloat(height))
    context.scaleBy(x: density, y: -density)
    context.translateBy(x: -etching.x * etching.s, y: -etching.y * etching.s)
    return context
}

private func fillEach(_ context: CGContext, _ ink: Ink, _ tint: CGColor) {
    context.setFillColor(tint)
    for shape in ink.shapes {
        context.addLines(between: shape.map { CGPoint(x: $0.x, y: $0.y) })
        context.fillPath()
    }
    for blot in ink.blots {
        context.fillEllipse(in: CGRect(x: blot.x - blot.r, y: blot.y - blot.r, width: blot.r * 2, height: blot.r * 2))
    }
}

private func fillOne(_ context: CGContext, _ ink: Ink, _ tint: CGColor) {
    context.setFillColor(tint)
    for shape in ink.shapes {
        context.addLines(between: shape.map { CGPoint(x: $0.x, y: $0.y) })
        context.closePath()
    }
    for blot in ink.blots {
        context.addEllipse(in: CGRect(x: blot.x - blot.r, y: blot.y - blot.r, width: blot.r * 2, height: blot.r * 2))
    }
    context.fillPath()
}

private func fillBySweep(_ context: CGContext, _ ink: Ink, _ etching: Etching, _ density: CGFloat) {
    guard let data = context.data else { return }
    let raster = Raster(context.width, context.height)
    raster.add(ink, density, etching.x * etching.s, etching.y * etching.s)
    // Red, green, blue, alpha in memory, already multiplied by the cover.
    let shades: [UInt32] = (0..<256).map { a in
        let red = UInt32((35 * a + 127) / 255), green = UInt32((23 * a + 127) / 255), blue = UInt32((18 * a + 127) / 255)
        return UInt32(a) << 24 | blue << 16 | green << 8 | red
    }
    let rowPixels = context.bytesPerRow / 4
    raster.print(into: data.bindMemory(to: UInt32.self, capacity: rowPixels * context.height), rowPixels: rowPixels, shades: shades)
}
#endif
