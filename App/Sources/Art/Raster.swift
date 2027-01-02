#if DEBUG
import Foundation

// Turns an engraving into pixels. It knows one thing that a general renderer does not:
// everything is one ink, and every shape turns the same way. So the edges of all shapes
// can be added into one sheet, and one sweep over the sheet gives how much of each pixel
// is covered. The work is the edges once and the pixels once, however many shapes there are.

/// How much ink lies on each pixel of a picture.
final class Raster {
    let width: Int
    let height: Int
    /// For each pixel, how much the cover changes there, going right. Two spare columns
    /// take what falls on the right edge.
    private let change: UnsafeMutablePointer<Float>
    private let stride: Int
    /// The changed part of each row, so that empty paper costs nothing.
    private let from: UnsafeMutablePointer<Int32>
    private let to: UnsafeMutablePointer<Int32>

    init(_ width: Int, _ height: Int) {
        self.width = width
        self.height = height
        stride = width + 2
        change = .allocate(capacity: stride * height)
        change.initialize(repeating: 0, count: stride * height)
        from = .allocate(capacity: height)
        from.initialize(repeating: Int32.max, count: height)
        to = .allocate(capacity: height)
        to.initialize(repeating: -1, count: height)
    }

    deinit {
        change.deallocate()
        from.deallocate()
        to.deallocate()
    }

    /// Adds the marks of a drawing. `scale` is pixels for each page unit, and the page
    /// starts at (x, y).
    func add(_ ink: Ink, _ scale: CGFloat, _ x: CGFloat, _ y: CGFloat) {
        let s = Float(scale), ox = Float(-x * scale), oy = Float(-y * scale)
        for shape in ink.shapes {
            shape.withUnsafeBufferPointer { points in
                guard let last = points.last else { return }
                var px = Float(last.x) * s + ox
                var py = Float(last.y) * s + oy
                for point in points {
                    let qx = Float(point.x) * s + ox
                    let qy = Float(point.y) * s + oy
                    edge(px, py, qx, qy)
                    px = qx
                    py = qy
                }
            }
        }
        // A dot is a few pixels wide. With 24 sides and the area of the circle it is round
        // to a hundredth of a pixel.
        let sides = 24
        let grow = (2 * Double.pi / (Double(sides) * sin(2 * Double.pi / Double(sides)))).squareRoot()
        let round: [SIMD2<Float>] = (0..<sides).map { i in
            let turn = 2 * Double.pi * Double(i) / Double(sides)
            return SIMD2(Float(cos(turn) * grow), Float(sin(turn) * grow))
        }
        round.withUnsafeBufferPointer { round in
            for blot in ink.blots {
                let cx = Float(blot.x) * s + ox, cy = Float(blot.y) * s + oy, r = Float(blot.r) * s
                var px = cx + round[sides - 1].x * r
                var py = cy + round[sides - 1].y * r
                for side in round {
                    let qx = cx + side.x * r
                    let qy = cy + side.y * r
                    edge(px, py, qx, qy)
                    px = qx
                    py = qy
                }
            }
        }
    }

    /// Adds one edge: in every row that it crosses, the area to its right.
    @inline(__always)
    private func edge(_ ax: Float, _ ay: Float, _ bx: Float, _ by: Float) {
        if ay == by { return }
        let way: Float = ay < by ? 1 : -1
        let x0 = ay < by ? ax : bx, y0 = ay < by ? ay : by
        let x1 = ay < by ? bx : ax, y1 = ay < by ? by : ay
        let tall = Float(height), wide = Float(width)
        if y1 <= 0 || y0 >= tall { return }
        let slope = (x1 - x0) / (y1 - y0)
        var top = max(y0, 0)
        var x = x0 + (top - y0) * slope
        let foot = min(y1, tall)
        var row = Int(top)
        while top < foot {
            let next = min(Float(row + 1), foot)
            let dy = next - top
            let xn = x + slope * dy
            // Left of the picture still covers all of the row, and right of it nothing.
            let left = min(max(min(x, xn), 0), wide)
            let right = min(max(max(x, xn), 0), wide)
            let d = way * dy
            let first = Int(left)
            let end = Int(right)
            let line = change + row * stride
            if Int32(first) < from[row] { from[row] = Int32(first) }
            if Int32(end) + 1 > to[row] { to[row] = Int32(end) + 1 }
            if first == end {
                // The edge stays in one pixel.
                let middle = (left + right) * 0.5 - Float(first)
                line[first] += d * (1 - middle)
                line[first + 1] += d * middle
            } else {
                let per = d / (right - left)
                let a = Float(first + 1) - left
                let start = 0.5 * per * a * a
                line[first] += start
                // What is covered up to and including each pixel, less what came before.
                var before = start
                var column = first + 1
                while column < end {
                    let now = per * (Float(column) + 0.5 - left)
                    line[column] += now - before
                    before = now
                    column += 1
                }
                let b = right - Float(end)
                let final = d - 0.5 * per * b * b
                line[end] += final - before
                line[end + 1] += d - final
            }
            x = xn
            top = next
            row += 1
        }
    }

    /// Writes the picture in one colour. `shades` holds the colour for each of 256 steps of cover.
    func print(into pixels: UnsafeMutablePointer<UInt32>, rowPixels: Int, shades: [UInt32]) {
        shades.withUnsafeBufferPointer { shades in
            for row in 0..<height {
                let end = min(width, Int(to[row]) + 1)
                if end <= Int(from[row]) { continue }
                let line = change + row * stride
                let out = pixels + row * rowPixels
                var cover: Float = 0
                for column in Int(from[row])..<end {
                    cover += line[column]
                    out[column] = shades[Int(min(abs(cover), 1) * 255 + 0.5)]
                }
            }
        }
    }
}
#endif
