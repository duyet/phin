import Foundation

// The engraver. A drawing becomes filled shapes and dots in one ink, so it has no
// paper colour of its own: flat colour can lie behind it, and one drawing can
// print dark or light. Tone comes only from the swell of a line or the spacing of dots.
//
// A drawing is made in its own units inside `at` and `back`. Widths and gaps are
// always page units, so a small picture gets fewer lines and not thinner ones.
//
// Like the rest of Art/, this is plain code that tools/preview can also run on Linux.

/// Tone from 0 (paper) to 1 (almost solid) at a place.
typealias Tone = (CGFloat, CGFloat) -> CGFloat
/// Whether a place belongs to a region.
typealias Zone = (CGFloat, CGFloat) -> Bool
/// Width of a stroke, from its progress (0 to 1) and the place.
typealias Swell = (CGFloat, CGFloat, CGFloat) -> CGFloat
/// One line of a set, from its position in the set.
typealias Curve = (CGFloat) -> [Pt]

struct Pt {
    var x: CGFloat
    var y: CGFloat
}

struct Blot {
    var x: CGFloat
    var y: CGFloat
    var r: CGFloat
}

/// A point on a stroke, on the page and in the units of the drawing.
struct Nib {
    var x: CGFloat
    var y: CGFloat
    var u: CGFloat
    var v: CGFloat
    var w: CGFloat
}

/// Where units of the drawing fall on the page.
struct Placing {
    var a: CGFloat
    var b: CGFloat
    var c: CGFloat
    var d: CGFloat
    var e: CGFloat
    var f: CGFloat
    var s: CGFloat
}

/// A region, with the placing it was given in.
struct Keep {
    var zone: Zone
    var m: Placing

    func allows(_ px: CGFloat, _ py: CGFloat) -> Bool {
        let x: CGFloat = px - self.m.c
        let y: CGFloat = py - self.m.f
        let k: CGFloat = self.m.a * self.m.e - self.m.b * self.m.d
        let u: CGFloat = (self.m.e * x - self.m.b * y) / k
        let v: CGFloat = (self.m.a * y - self.m.d * x) / k
        return self.zone(u, v)
    }
}

final class Ink {
    var shapes: [[Pt]] = []
    var blots: [Blot] = []
    var dice: Dice
    var m: Placing
    var placings: [Placing] = []
    var zones: [Keep] = []
    /// How much a line trembles, in page units.
    var wander: CGFloat = 0.22

    init(_ seed: Int, _ scale: CGFloat) {
        self.dice = Dice(seed)
        self.m = Placing(a: scale, b: 0, c: 0, d: 0, e: scale, f: 0, s: scale)
    }

    // MARK: Placing

    func at(_ x: CGFloat, _ y: CGFloat, _ s: CGFloat, _ turn: CGFloat) {
        let o: Placing = self.m
        self.placings.append(o)
        let co: CGFloat = cosine(turn) * s
        let si: CGFloat = sine(turn) * s
        self.m = Placing(
            a: o.a * co + o.b * si, b: o.b * co - o.a * si, c: o.a * x + o.b * y + o.c,
            d: o.d * co + o.e * si, e: o.e * co - o.d * si, f: o.d * x + o.e * y + o.f,
            s: o.s * s
        )
    }

    func back() {
        if self.placings.isEmpty { return }
        self.m = self.placings.removeLast()
    }

    /// Draws only inside the region until `free` is called.
    func only(_ zone: @escaping Zone) {
        self.zones.append(Keep(zone: zone, m: self.m))
    }

    func free() {
        self.zones.removeLast()
    }

    func shows(_ x: CGFloat, _ y: CGFloat) -> Bool {
        for keep in self.zones {
            if !keep.allows(x, y) { return false }
        }
        return true
    }

    // MARK: Marks

    /// One stroke that swells. It breaks where it is too thin or covered.
    func stroke(_ line: [Pt], _ swell: @escaping Swell) {
        self.strokeOver(line, swell, 0.32)
    }

    func strokeOver(_ line: [Pt], _ swell: @escaping Swell, _ least: CGFloat) {
        var path: [Nib] = []
        for i in 0..<line.count {
            let p: Pt = line[i]
            let x: CGFloat = self.m.a * p.x + self.m.b * p.y + self.m.c
            let y: CGFloat = self.m.d * p.x + self.m.e * p.y + self.m.f
            if i > 0 {
                let from: Nib = path[path.count - 1]
                let steps: Int = max(1, Int(ceil(distance(x - from.x, y - from.y) / 2.4)))
                for j in 1..<(steps + 1) {
                    let t: CGFloat = CGFloat(j) / CGFloat(steps)
                    path.append(Nib(x: lerp(from.x, x, t), y: lerp(from.y, y, t), u: lerp(from.u, p.x, t), v: lerp(from.v, p.y, t), w: 0))
                }
            } else {
                path.append(Nib(x: x, y: y, u: p.x, v: p.y, w: 0))
            }
        }
        if path.count < 2 { return }
        let a: CGFloat = self.dice.next() * tau
        let b: CGFloat = self.dice.next() * tau
        let last: CGFloat = CGFloat(path.count - 1)
        for i in 0..<path.count {
            path[i].w = swell(CGFloat(i) / last, path[i].u, path[i].v)
        }
        var run: [Nib] = []
        for i in 0..<path.count {
            let q: Nib = path[i]
            let thick: Bool = q.w >= least
            if thick && self.shows(q.x, q.y) {
                if run.isEmpty && i > 0 && path[i - 1].w >= least { run.append(self.edge(q, path[i - 1], q.w)) }
                let n: CGFloat = CGFloat(i)
                let shake: CGFloat = (sine(n * 0.09 + a) + sine(n * 0.23 + b) * 0.5) * self.wander * 0.6
                run.append(Nib(x: q.x, y: q.y + shake, u: 0, v: 0, w: q.w))
            } else if !run.isEmpty {
                if thick { run.append(self.edge(path[i - 1], q, run[run.count - 1].w)) }
                self.ribbon(run)
                run = []
            }
        }
        self.ribbon(run)
    }

    /// The last visible point between a visible one and a covered one.
    func edge(_ seen: Nib, _ hidden: Nib, _ w: CGFloat) -> Nib {
        var ax: CGFloat = seen.x
        var ay: CGFloat = seen.y
        var bx: CGFloat = hidden.x
        var by: CGFloat = hidden.y
        for _ in 0..<6 {
            let mx: CGFloat = (ax + bx) / 2
            let my: CGFloat = (ay + by) / 2
            if self.shows(mx, my) {
                ax = mx
                ay = my
            } else {
                bx = mx
                by = my
            }
        }
        return Nib(x: ax, y: ay, u: 0, v: 0, w: w)
    }

    func ribbon(_ run: [Nib]) {
        let n: Int = run.count
        if n < 2 { return }
        var left: [Pt] = []
        var right: [Pt] = []
        for i in 0..<n {
            let from: Nib = run[max(0, i - 1)]
            let to: Nib = run[min(n - 1, i + 1)]
            let dx: CGFloat = to.x - from.x
            let dy: CGFloat = to.y - from.y
            let l: CGFloat = max(0.0001, distance(dx, dy))
            let nx: CGFloat = -dy / l * run[i].w * 0.5
            let ny: CGFloat = dx / l * run[i].w * 0.5
            left.append(Pt(x: run[i].x + nx, y: run[i].y + ny))
            right.append(Pt(x: run[i].x - nx, y: run[i].y - ny))
        }
        for i in 0..<n { left.append(right[n - 1 - i]) }
        self.fillPage(left)
    }

    /// A line of one width. `taper` is the share of its length that thins out at each end.
    func line(_ points: [Pt], _ w: CGFloat, _ taper: CGFloat) {
        if taper > 0 {
            self.stroke(points, { (t: CGFloat, x: CGFloat, y: CGFloat) -> CGFloat in w * (0.45 + 0.55 * clamp(min(t, 1 - t) / taper, 0, 1)) })
        } else {
            self.stroke(points, { (t: CGFloat, x: CGFloat, y: CGFloat) -> CGFloat in w })
        }
    }

    func rim(_ points: [Pt], _ w: CGFloat) {
        self.line(points, w, 0)
    }

    func seg(_ x0: CGFloat, _ y0: CGFloat, _ x1: CGFloat, _ y1: CGFloat, _ w: CGFloat) {
        self.line([Pt(x: x0, y: y0), Pt(x: x1, y: y1)], w, 0)
    }

    func fill(_ points: [Pt]) {
        var page: [Pt] = []
        for p in points {
            page.append(Pt(x: self.m.a * p.x + self.m.b * p.y + self.m.c, y: self.m.d * p.x + self.m.e * p.y + self.m.f))
        }
        self.fillPage(page)
    }

    /// Shapes all turn the same way, so that crossing lines never cancel out.
    func fillPage(_ points: [Pt]) {
        var area: CGFloat = 0
        let n: Int = points.count
        for i in 0..<n {
            let p: Pt = points[i]
            let q: Pt = points[(i + 1) % n]
            area += p.x * q.y - q.x * p.y
        }
        if area >= 0 {
            self.shapes.append(points)
            return
        }
        var turned: [Pt] = []
        for i in 0..<n { turned.append(points[n - 1 - i]) }
        self.shapes.append(turned)
    }

    /// `r` is in page units.
    func dot(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
        let px: CGFloat = self.m.a * x + self.m.b * y + self.m.c
        let py: CGFloat = self.m.d * x + self.m.e * y + self.m.f
        if self.shows(px, py) { self.blots.append(Blot(x: px, y: py, r: r)) }
    }

    // MARK: Tone

    /// Lines `gap` page units apart that swell with the tone.
    func hatch(_ curves: [[Pt]], _ tone: @escaping Tone, _ gap: CGFloat) {
        for curve in curves {
            self.strokeOver(curve, { (t: CGFloat, x: CGFloat, y: CGFloat) -> CGFloat in clamp(tone(x, y), 0, 1) * gap * 0.92 }, 0.34)
        }
    }

    /// A set of lines from one position to another.
    func rows(_ from: CGFloat, _ to: CGFloat, _ gap: CGFloat, _ make: Curve) -> [[Pt]] {
        var out: [[Pt]] = []
        var y: CGFloat = from
        while y < to {
            out.append(make(y))
            y += gap / self.m.s
        }
        return out
    }

    /// Straight parallel lines over a box, at an angle.
    func rules(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ angle: CGFloat, _ gap: CGFloat) -> [[Pt]] {
        let cx: CGFloat = x + w / 2
        let cy: CGFloat = y + h / 2
        let reach: CGFloat = distance(w, h) / 2
        let co: CGFloat = cosine(angle)
        let si: CGFloat = sine(angle)
        var out: [[Pt]] = []
        var d: CGFloat = -reach
        while d <= reach {
            let mx: CGFloat = cx - si * d
            let my: CGFloat = cy + co * d
            out.append([Pt(x: mx - co * reach, y: my - si * reach), Pt(x: mx + co * reach, y: my + si * reach)])
            d += gap / self.m.s
        }
        return out
    }

    /// Dots, denser and larger with tone.
    func stipple(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ tone: @escaping Tone, _ gap: CGFloat, _ r0: CGFloat, _ r1: CGFloat) {
        let g: CGFloat = gap / self.m.s
        var odd: Bool = false
        var v: CGFloat = y
        while v <= y + h {
            var u: CGFloat = odd ? x + g / 2 : x
            while u <= x + w {
                let a: CGFloat = u + (self.dice.next() - 0.5) * g * 0.9
                let b: CGFloat = v + (self.dice.next() - 0.5) * g * 0.9
                let t: CGFloat = clamp(tone(a, b), 0, 1)
                if self.dice.next() < t * 1.15 { self.dot(a, b, lerp(r0, r1, t * self.dice.next())) }
                u += g
            }
            v += g * 0.87
            odd = !odd
        }
    }
}

// MARK: Outlines

func arcPts(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ a: CGFloat, _ b: CGFloat) -> [Pt] {
    let steps: Int = max(10, Int(ceil(abs(b - a) * max(rx, ry) / 3)))
    var out: [Pt] = []
    for i in 0..<(steps + 1) {
        let t: CGFloat = lerp(a, b, CGFloat(i) / CGFloat(steps))
        out.append(Pt(x: x + cosine(t) * rx, y: y + sine(t) * ry))
    }
    return out
}

func ring(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> [Pt] { return arcPts(x, y, rx, ry, 0, tau) }

/// The near half of a level circle.
func front(_ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> [Pt] { return arcPts(0, y, rx, ry, pi, 0) }

/// Points from a flat list: x, y, x, y.
func pts(_ list: [CGFloat]) -> [Pt] {
    var out: [Pt] = []
    var i: Int = 0
    while i + 1 < list.count {
        out.append(Pt(x: list[i], y: list[i + 1]))
        i += 2
    }
    return out
}

func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> [Pt] {
    return pts([x, y, x + w, y, x + w, y + h, x, y + h])
}

func shut(_ points: [Pt]) -> [Pt] { return joined([points, [points[0]]]) }

func joined(_ parts: [[Pt]]) -> [Pt] {
    var out: [Pt] = []
    for part in parts {
        for p in part { out.append(p) }
    }
    return out
}

func mirror(_ points: [Pt]) -> [Pt] {
    var out: [Pt] = []
    for p in points { out.append(Pt(x: -p.x, y: p.y)) }
    return out
}

func backwards(_ points: [Pt]) -> [Pt] {
    var out: [Pt] = []
    for i in 0..<points.count { out.append(points[points.count - 1 - i]) }
    return out
}

/// A curve from eight numbers: start, two handles, end.
func bend(_ c: [CGFloat]) -> [Pt] {
    var out: [Pt] = []
    for i in 0..<25 {
        let t: CGFloat = CGFloat(i) / 24
        let u: CGFloat = 1 - t
        let k0: CGFloat = u * u * u
        let k1: CGFloat = 3 * u * u * t
        let k2: CGFloat = 3 * u * t * t
        let k3: CGFloat = t * t * t
        let x: CGFloat = k0 * c[0] + k1 * c[2] + k2 * c[4] + k3 * c[6]
        let y: CGFloat = k0 * c[1] + k1 * c[3] + k2 * c[5] + k3 * c[7]
        out.append(Pt(x: x, y: y))
    }
    return out
}

// MARK: Regions

func insideOf(_ points: [Pt], _ x: CGFloat, _ y: CGFloat) -> Bool {
    var hit: Bool = false
    var j: Int = points.count - 1
    for i in 0..<points.count {
        let p: Pt = points[i]
        let q: Pt = points[j]
        if (p.y > y) != (q.y > y) {
            let at: CGFloat = (q.x - p.x) * (y - p.y) / (q.y - p.y) + p.x
            if x < at { hit = !hit }
        }
        j = i
    }
    return hit
}

func inside(_ points: [Pt]) -> Zone {
    return { (x: CGFloat, y: CGFloat) -> Bool in insideOf(points, x, y) }
}

func inEllipse(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Zone {
    return { (x: CGFloat, y: CGFloat) -> Bool in distance((x - cx) / rx, (y - cy) / ry) < 1 }
}

func both(_ a: @escaping Zone, _ b: @escaping Zone) -> Zone {
    return { (x: CGFloat, y: CGFloat) -> Bool in a(x, y) && b(x, y) }
}

func outside(_ a: @escaping Zone) -> Zone {
    return { (x: CGFloat, y: CGFloat) -> Bool in !a(x, y) }
}

/// Tone between listed stops.
func ramp(_ stops: [[CGFloat]], _ x: CGFloat) -> CGFloat {
    if x <= stops[0][0] { return stops[0][1] }
    for i in 1..<stops.count {
        let a: CGFloat = stops[i - 1][0]
        let b: CGFloat = stops[i][0]
        if x <= b { return lerp(stops[i - 1][1], stops[i][1], (x - a) / (b - a)) }
    }
    return stops[stops.count - 1][1]
}
