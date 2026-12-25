import Foundation
import PhinCore

// The things of the game, engraved. Sizes are the stage units of Game/Stage.swift:
// the glass is 205 tall, 76 and 58 in radius; the chamber 98 tall, 75 and 70 in
// radius; the plate 94 in radius.

let wallH: CGFloat = 98
/// Where the plate of the phin lies when it stands on the glass, seen from the side.
let seatY: CGFloat = -210.8
/// Top of the chamber above the plate, in the cut drawings.
let cutTop: CGFloat = -103

/// Depth of the curve of the glass at a height.
func glassRy(_ y: CGFloat) -> CGFloat { return 21 - y / glassH * 6.4 }
func chamberR(_ y: CGFloat) -> CGFloat { return lerp(70, 75, -y / wallH) }

let metalTones: [[CGFloat]] = [[-1, 0.8], [-0.86, 0.42], [-0.7, 0.06], [-0.5, 0], [-0.36, 0.2], [-0.1, 0.46], [0.08, 0.34], [0.3, 0.12], [0.44, 0.3], [0.7, 0.82], [0.86, 0.96], [0.95, 0.62], [1, 0.5]]
let liquidTones: [[CGFloat]] = [[-1, 0.3], [-0.8, 0.02], [-0.62, -0.28], [-0.5, 0], [0.4, 0.06], [0.8, 0.16], [1, 0.26]]
let enamelTones: [[CGFloat]] = [[-1, 0.62], [-0.8, 0.22], [-0.62, 0], [-0.42, 0.04], [0, 0.5], [0.5, 0.86], [0.84, 0.95], [1, 0.55]]

/// Polished aluminium with light from the upper left. -1 is the left edge and 1 the right.
func metal(_ x: CGFloat) -> CGFloat { return ramp(metalTones, x) }
func liquid(_ x: CGFloat) -> CGFloat { return ramp(liquidTones, x) }

// MARK: Seen from a little above

func etchPhin(_ k: Ink, _ lid: Bool) {
    let g: CGFloat = 3.3
    let wall: [Pt] = joined([arcPts(0, -wallH, 75, 33.5, pi, tau), arcPts(0, -2, 70, 25.9, 0, pi)])
    // Plate
    k.only(outside(inside(wall)))
    k.rim(ring(0, 0, 94, 34.5), 1.5)
    k.rim(ring(0, 0.5, 86, 30), 0.7)
    k.stroke(arcPts(0, 5, 94, 34.5, 0.02, pi - 0.02), { (t: CGFloat, x: CGFloat, y: CGFloat) -> CGFloat in 1.2 + 1.8 * sine(t * pi) })
    k.only(inEllipse(0, 0, 85, 29.5))
    k.hatch(k.rows(-34, 34, g, { (y: CGFloat) -> [Pt] in pts([-90, y, 90, y]) }), plateShade, g)
    k.free()
    k.free()
    // Chamber
    k.only(both(inside(wall), outside(inEllipse(0, -wallH, 76.5, 34.5))))
    k.hatch(k.rows(-wallH, 0, g, { (y: CGFloat) -> [Pt] in front(y, chamberR(y), 26 - y * 0.076) }), { (x: CGFloat, y: CGFloat) -> CGFloat in metal(x / 74) * 0.94 }, g)
    k.rim(front(-46, 72.6, 29.6), 1.5)
    k.rim(front(-43.4, 72.5, 29.6), 0.6)
    k.rim(front(-39, 72.6, 29.6), 1.5)
    k.rim(front(-36.4, 72.5, 29.6), 0.6)
    k.free()
    k.seg(-75, -wallH, -70, -2, 1.5)
    k.seg(75, -wallH, 70, -2, 2.2)
    k.rim(front(-2, 70, 25.9), 2)
    if lid {
        k.at(0, -wallH - 1, 1, 0)
        etchLid(k)
        k.back()
        return
    }
    k.rim(ring(0, -wallH, 76.5, 34.5), 1.8)
    k.rim(ring(0, -wallH, 71, 31), 1.2)
}

func plateShade(_ x: CGFloat, _ y: CGFloat) -> CGFloat {
    let near: CGFloat = clamp(1.32 - distance(x / 70, y / 25.9) * 0.95, 0, 1)
    return near * (x > -30 ? 1.5 : 0.5) + (x > 40 ? 0.22 : 0)
}

/// The inside of the wall, down to the holes. The origin is the centre of the opening.
func etchWell(_ k: Ink) {
    let g: CGFloat = 3
    k.only(inEllipse(0, 0, 70.4, 30.4))
    k.hatch(k.rows(0, 80, g, { (y: CGFloat) -> [Pt] in arcPts(0, y, 70, 30.5, pi, tau) }), { (x: CGFloat, y: CGFloat) -> CGFloat in 0.5 + metal(-x / 72) * 0.5 }, g)
    k.free()
}

/// The top of the ground coffee, heaped a little where it falls.
func etchBed(_ k: Ink) {
    k.only(inEllipse(0, 0, 70, 30.5))
    k.stipple(-72, -32, 144, 64, { (x: CGFloat, y: CGFloat) -> CGFloat in 0.85 - 0.35 * clamp(1 - distance((x + 6) / 40, (y + 14) / 12), 0, 1) }, 2.3, 0.5, 1.15)
    k.free()
    k.rim(arcPts(0, 0, 70, 30.5, pi, tau), 1)
}

/// The lid. The origin is the centre of its bottom edge.
func etchLid(_ k: Ink) {
    let g: CGFloat = 3
    let top: Zone = inEllipse(0, -5, 77, 33.5)
    let knob: Zone = inEllipse(0, -21, 13, 9.5)
    k.only(outside(knob))
    k.rim(ring(0, -5, 77, 33.5), 1.4)
    k.rim(front(3, 77, 33.5), 2.2)
    k.seg(-77, -5, -77, 3, 1.4)
    k.seg(77, -5, 77, 3, 1.4)
    k.only(outside(top))
    k.hatch(k.rows(-4, 4, 2.2, { (y: CGFloat) -> [Pt] in front(y, 77, 33.5) }), { (x: CGFloat, y: CGFloat) -> CGFloat in metal(x / 77) }, 2.2)
    k.free()
    k.rim(ring(0, -7, 55, 23), 1)
    k.rim(ring(0, -5.4, 57.5, 24.6), 0.5)
    // Turned metal: light falls in two opposite wedges.
    k.only(top)
    k.hatch(k.rows(12, 76, g / 0.7, { (r: CGFloat) -> [Pt] in ring(0, -6, r, r * 0.43) }), { (x: CGFloat, y: CGFloat) -> CGFloat in 0.42 - 0.62 * cosine(2 * (angleOf((y + 6) / 0.43, x) + 0.75)) }, g)
    k.free()
    k.line(arcPts(3, -9, 15, 6.4, -0.4, pi * 0.9), 2.4, 0.12)
    k.free()
    k.rim(ring(0, -21, 13, 9.5), 1.2)
    k.only(knob)
    k.hatch(k.rows(-32, -10, 2, { (y: CGFloat) -> [Pt] in arcPts(0, y, 13, 4, pi, 0) }), { (x: CGFloat, y: CGFloat) -> CGFloat in 0.95 - 0.95 * clamp(1.1 - distance((x + 4) / 6, (y + 24) / 4), 0, 1) }, 2)
    k.free()
}

/// The empty glass. An unopened drink is only this, without its thick foot.
func etchGlass(_ k: Ink, _ foot: Bool) {
    k.rim(ring(0, -glassH, 76, 27.4), 1.3)
    k.rim(ring(0, -glassH + 0.6, 71.5, 25), 0.7)
    k.seg(-76, -glassH, -58, 0, 1.4)
    k.seg(76, -glassH, 58, 0, 2)
    k.rim(front(0, 58, 21), 2.2)
    if !foot {
        k.rim(front(glassFloor, innerR(glassFloor), 19), 0.8)
        return
    }
    k.hatch(k.rows(-11, 0, 2.6, { (y: CGFloat) -> [Pt] in front(y, glassR(y), glassRy(y)) }), { (x: CGFloat, y: CGFloat) -> CGFloat in 0.22 + 0.5 * metal(x / 58) }, 2.6)
    // Light on the front.
    k.line(pts([-62, -glassH + 34, -49, -26]), 0.8, 0.12)
    k.line(pts([-57, -glassH + 36, -52, -110]), 0.6, 0.12)
}

/// Dots for milk and cream. The origin is the floor of the layer; it is cut to size when used.
func etchDots(_ k: Ink, _ tone: CGFloat, _ gap: CGFloat) {
    k.stipple(-78, -124, 156, 160, { (x: CGFloat, y: CGFloat) -> CGFloat in tone + liquid(x / 70) * 0.8 }, gap, 0.45, 0.9)
}

/// The second set of lines that makes avocado.
func etchCross(_ k: Ink) {
    k.hatch(k.rules(-78, -124, 156, 160, 0.9, 4.8), { (x: CGFloat, y: CGFloat) -> CGFloat in 0.22 + liquid(x / 70) }, 3.2)
}

/// One ice cube, 30 units wide, before it is turned.
func etchCube(_ k: Ink) {
    let h: CGFloat = 15
    k.rim(shut(box(-h, -h, h * 2, h * 2)), 1.2)
    k.only(inside(box(-h, -h, h * 2, h * 2)))
    k.rim(pts([-h, h * 0.35, h * 0.4, h * 0.35, h, h * 0.8]), 0.7)
    k.seg(h * 0.4, -h * 1.2, h * 0.4, h * 0.35, 0.7)
    k.only(inside(box(h * 0.36, -h, h * 0.66, h * 2)))
    k.hatch(k.rules(h * 0.4, -h, h * 0.62, h * 2, pi / 2 + 0.2, 2.6), { (x: CGFloat, y: CGFloat) -> CGFloat in 0.34 }, 2.6)
    k.free()
    k.line(pts([-h * 0.65, -h * 0.6, -h * 0.1, -h * 0.6]), 0.9, 0.12)
    k.free()
}

func etchIceCream(_ k: Ink) {
    k.rim(ring(0, 0, 40, 36), 1.4)
    k.only(inEllipse(0, 0, 40, 36))
    k.stipple(-40, -36, 80, 74, { (x: CGFloat, y: CGFloat) -> CGFloat in power(clamp(distance((x + 14) / 60, (y + 14) / 52), 0, 1), 1.6) * 1.1 }, 3, 0.4, 1)
    k.free()
}

/// The glass throws its shade to the right, in level lines.
func etchShade(_ k: Ink) {
    let foot: [Pt] = joined([pts([-58, 0]), arcPts(0, 0, 59.5, 22, pi, 0), pts([80, -205, -80, -205])])
    k.only(outside(inside(foot)))
    k.only(inside(box(-20, -16, 200, 44)))
    k.hatch(k.rules(0, -16, 170, 44, 0, 3.4), { (x: CGFloat, y: CGFloat) -> CGFloat in 1.7 * (1 - distance((x - 66) / 92, (y - 4) / 17)) }, 3.4)
    k.free()
    k.free()
}

/// Enamel kettle. The origin is the tip of the spout.
func etchKettle(_ k: Ink) {
    let g: CGFloat = 3
    let body: [Pt] = joined([
        bend([78, -20, 54, -10, 44, 22, 52, 50]), bend([52, 50, 55, 62, 60, 63, 68, 64]),
        bend([68, 64, 98, 69, 126, 69, 156, 64]), bend([156, 64, 164, 63, 169, 62, 172, 50]),
        bend([172, 50, 180, 22, 170, -10, 146, -20]), bend([146, -20, 124, -14, 100, -14, 78, -20]),
    ])
    let under: [Pt] = bend([66, 48, 38, 48, 34, 18, 7, 4])
    let over: [Pt] = bend([7, -8, 32, -4, 42, 12, 66, 10])
    let cap: [Pt] = joined([bend([79, -20, 86, -36, 138, -36, 145, -20]), bend([145, -20, 124, -13, 100, -13, 79, -20])])
    k.only(outside(inside(body)))
    k.rim(under, 1.8)
    k.rim(over, 1.3)
    k.rim(pts([7, 4, -1, -1, 7, -8]), 1.8)
    k.only(inside(joined([under, pts([-1, -1]), over])))
    k.hatch(k.rules(-4, -12, 76, 66, 0.72 + pi / 2, g), { (x: CGFloat, y: CGFloat) -> CGFloat in clamp((y - x * 0.42 + 4) / 24, 0, 1) * 0.9 }, g)
    k.free()
    k.free()
    k.only(outside(inside(cap)))
    k.rim(body, 1.6)
    k.only(inside(body))
    k.hatch(k.rows(-34, 72, g, { (y: CGFloat) -> [Pt] in bend([40, y, 80, y + 13, 140, y + 13, 184, y]) }), { (x: CGFloat, y: CGFloat) -> CGFloat in ramp(enamelTones, (x - 112) / 62) * (y > 52 ? 1.15 : 1) }, g)
    k.rim(bend([54, 56, 90, 70, 134, 70, 170, 56]), 1.6)
    k.free()
    k.free()
    k.rim(cap, 1.4)
    k.only(inside(cap))
    k.hatch(k.rows(-40, -12, 2.7, { (y: CGFloat) -> [Pt] in bend([76, y, 96, y + 7, 128, y + 7, 148, y]) }), { (x: CGFloat, y: CGFloat) -> CGFloat in clamp((x - 92) / 46, 0, 1) * 0.9 }, 2.7)
    k.free()
    k.rim(ring(112, -37, 7, 6), 1.2)
    k.only(inEllipse(112, -37, 7, 6))
    k.hatch(k.rows(-44, -30, 2, { (y: CGFloat) -> [Pt] in pts([104, y, 120, y]) }), { (x: CGFloat, y: CGFloat) -> CGFloat in clamp((x - 107) / 9, 0, 1) }, 2)
    k.free()
    // Handle and grip
    let grip: Zone = inEllipse(112, -76, 26, 7)
    k.only(both(outside(inside(body)), outside(inside(cap))))
    k.only(outside(grip))
    k.rim(bend([72, -10, 62, -96, 162, -96, 152, -10]), 1.3)
    k.rim(bend([77, -12, 69, -89, 155, -89, 147, -12]), 1.3)
    k.free()
    k.free()
    k.rim(ring(112, -76, 26, 7), 1.3)
    k.only(grip)
    k.hatch(k.rows(-84, -68, 2.4, { (y: CGFloat) -> [Pt] in bend([84, y + 3, 100, y - 2, 124, y - 2, 140, y + 3]) }), { (x: CGFloat, y: CGFloat) -> CGFloat in clamp((y + 82) / 12, 0, 1) * 0.95 }, 2.4)
    k.free()
}

/// Silhouette of the scoop, to keep what is behind it clear.
func scoopShape() -> [Pt] {
    return joined([arcPts(34, -2, 36, 15, pi, tau), pts([190, -26, 198, -17, 190, -10, 68, 8]), arcPts(34, 0, 35.5, 31, 0, pi)])
}

/// Coffee scoop. The origin is the lip that pours; the handle runs up to the right.
func etchScoop(_ k: Ink) {
    let bowl: [Pt] = joined([arcPts(34, 0, 34, 10, pi, tau), arcPts(34, 0, 34, 30, 0, pi)])
    k.only(outside(inside(bowl)))
    k.seg(66, -3, 190, -22, 1.3)
    k.seg(66, 5, 190, -13, 1.8)
    k.rim(arcPts(190, -17.5, 7, 4.7, -pi / 2, pi / 2), 1.6)
    k.hatch([pts([70, 3, 188, -14.6]), pts([90, -2, 188, -16.5])], { (x: CGFloat, y: CGFloat) -> CGFloat in 0.36 }, 2.8)
    k.free()
    k.rim(ring(34, 0, 34, 10), 1.3)
    k.rim(arcPts(34, 0, 34, 30, pi, 0), 2)
    k.only(both(inside(bowl), outside(inEllipse(34, 0, 34, 10))))
    k.hatch(k.rows(0, 31, 2.8, { (y: CGFloat) -> [Pt] in arcPts(34, y, 34, 10, pi, 0) }), { (x: CGFloat, y: CGFloat) -> CGFloat in metal((x - 34) / 34) }, 2.8)
    k.free()
}

/// The coffee in the scoop, heaped over the rim.
func etchHeap(_ k: Ink) {
    k.only(inside(joined([arcPts(34, 1, 31, 15, pi, tau), arcPts(34, 0, 31, 7.6, 0, pi)])))
    k.stipple(0, -18, 70, 30, { (x: CGFloat, y: CGFloat) -> CGFloat in x > 34 ? 0.97 : 0.62 }, 2.3, 0.5, 1.1)
    k.free()
    k.line(arcPts(34, 1, 31, 15, pi, tau), 0.8, 0.12)
}

// MARK: Cut open

/// Cut metal: an outline and even lines at 45 degrees.
func cut(_ k: Ink, _ shape: [Pt], _ tone: CGFloat) {
    var x0: CGFloat = 9999
    var x1: CGFloat = -9999
    var y0: CGFloat = 9999
    var y1: CGFloat = -9999
    for p in shape {
        x0 = min(x0, p.x)
        x1 = max(x1, p.x)
        y0 = min(y0, p.y)
        y1 = max(y1, p.y)
    }
    k.rim(shut(shape), 1.2)
    let wander: CGFloat = k.wander
    k.wander = 0
    k.only(inside(shape))
    k.hatch(k.rules(x0, y0, x1 - x0, y1 - y0, -pi / 4, 2.7), { (x: CGFloat, y: CGFloat) -> CGFloat in tone }, 2.7)
    k.free()
    k.wander = wander
}

/// A flat plate with round holes, cut through its middle.
func cutPlate(_ k: Ink, _ half: CGFloat, _ y: CGFloat, _ thick: CGFloat, _ reach: CGFloat, _ gap: CGFloat, _ hole: CGFloat) {
    let count: Int = Int(ceil(reach / gap - 0.5))
    var x: CGFloat = -half
    for i in 0..<(count * 2) {
        let middle: CGFloat = (CGFloat(i - count) + 0.5) * gap
        cut(k, box(x, y, middle - hole / 2 - x, thick), 0.5)
        x = middle + hole / 2
    }
    cut(k, box(x, y, half - x, thick), 0.5)
}

/// Chamber and plate, cut. The origin is where the plate sits on the glass.
func etchCutPhin(_ k: Ink) {
    let side: [Pt] = pts([70, -5, 75, -100, 79, -102, 79, -105.6, 71.4, -105.6, 66.4, -5])
    cut(k, side, 0.42)
    cut(k, mirror(side), 0.42)
    cutPlate(k, 70, -6, 3, 58, 11, 3.2)
    let plate: [Pt] = pts([63, 2.4, 88, 2.4, 93, -2.8, 96, -1.4, 90, 5.8, 66, 5.8, 66, 13, 62.6, 13, 62.6, 2.4])
    cut(k, plate, 0.42)
    cut(k, mirror(plate), 0.42)
    cutPlate(k, 62.6, 2.4, 3.4, 50, 14.6, 4)
}

/// Inner half width of the chamber at a height, in the cut drawings.
func cutR(_ y: CGFloat) -> CGFloat { return 66.4 + (-5 - y) / wallH * 5 }

/// Wet coffee that fills the chamber. It is cut to the depth of the bed when used.
func etchPack(_ k: Ink) {
    let top: CGFloat = -76
    k.only(inside(pts([-cutR(top), top, cutR(top), top, cutR(-5), -6.4, -cutR(-5), -6.4])))
    k.stipple(-76, top, 152, 71, { (x: CGFloat, y: CGFloat) -> CGFloat in 0.8 + 0.3 * sine(x * 0.07 + y * 0.09) + (y + 73) / 160 }, 3, 0.55, 1.25)
    k.free()
}

/// The press: a pierced disc on a stem. The origin is the top of the disc.
func etchPress(_ k: Ink) {
    cutPlate(k, 66.5, 0, 3.2, 60, 9.4, 3)
    k.rim(shut(box(-2.2, -21, 4.4, 21)), 1)
    k.rim(ring(0, -26, 6.6, 5.4), 2.4)
}

/// The lid, cut. The origin is on the rim of the chamber.
func etchCutLid(_ k: Ink) {
    let half: [Pt] = pts([0, -10, 54, -10, 58, -5, 79, -5, 82.6, -2.6, 82.6, 9, 79.4, 9, 79.4, -1.4, 55, -1.4, 52, -6.6, 0, -6.6])
    cut(k, joined([half, backwards(mirror(half))]), 0.42)
    cut(k, pts([-3, -10, -3, -14, -11, -17, -12, -24, -6, -28, 6, -28, 12, -24, 11, -17, 3, -14, 3, -10]), 0.7)
}

/// The glass, cut. Glass is not metal: pairs of lines, wide apart.
func etchCutGlass(_ k: Ink) {
    let a: CGFloat = innerR(glassFloor) - 5
    let b: CGFloat = a - 6
    let low: CGFloat = glassFloor - 3
    let right: [Pt] = pts([b, glassFloor, a, low, 71.5, -205, 76, -205, 58, 0])
    let shell: [Pt] = joined([right, backwards(mirror(right))])
    k.rim(shut(shell), 1.3)
    k.wander = 0
    k.only(inside(shell))
    for i in 0..<2 {
        let x: CGFloat = -76 + CGFloat(i) * 2.6 / k.m.s
        for line in k.rules(x, -glassH, 152, glassH, -pi / 4, 11) { k.line(line, 0.76, 0) }
    }
    k.free()
}

/// Brewed coffee in the cut glass, as deep as it can get.
func etchCutPool(_ k: Ink) {
    let a: CGFloat = innerR(glassFloor) - 5
    let b: CGFloat = a - 6
    let top: CGFloat = glassFloor - 100
    let wide: CGFloat = innerR(top)
    let low: CGFloat = glassFloor - 2
    let floor: CGFloat = glassFloor - 0.8
    let right: [Pt] = pts([wide, top, a, low, b, floor])
    k.only(inside(joined([right, backwards(mirror(right))])))
    k.hatch(k.rows(top, glassFloor, 3, { (y: CGFloat) -> [Pt] in pts([-80, y, 80, y]) }), { (x: CGFloat, y: CGFloat) -> CGFloat in 0.42 + 0.3 * clamp(1 + (y - glassFloor) / 76, 0, 1) + 0.12 * sine(x * 0.12 + y) }, 3)
    k.free()
}

// MARK: From the front, uncut

/// Upright lines on a round wall, closer together towards its edges.
func staves(_ k: Ink, _ rTop: CGFloat, _ rFoot: CGFloat, _ yTop: CGFloat, _ yFoot: CGFloat, _ gap: CGFloat) -> [[Pt]] {
    let n: Int = Int((rTop * k.m.s * pi / gap).rounded())
    var out: [[Pt]] = []
    for i in 1..<n {
        let u: CGFloat = sine((CGFloat(i) / CGFloat(n) - 0.5) * pi)
        out.append(pts([u * rTop, yTop, u * rFoot, yFoot]))
    }
    return out
}

func inBands(_ y: CGFloat) -> Bool {
    if y > -50 && y < -47.4 { return true }
    return y > -43 && y < -40.4
}

func etchPhinFront(_ k: Ink) {
    let g: CGFloat = 3.1
    k.seg(-75, cutTop, -70, -5, 1.5)
    k.seg(75, cutTop, 70, -5, 2.2)
    k.only({ (x: CGFloat, y: CGFloat) -> Bool in !inBands(y) })
    k.hatch(staves(k, 75, 70, cutTop + 9, -5, g), { (x: CGFloat, y: CGFloat) -> CGFloat in metal(x / chamberR(y + 5)) * 0.9 }, g)
    k.free()
    k.seg(-73, -50, 73, -50, 1.4)
    k.seg(-73, -47.4, 73, -47.4, 0.7)
    k.seg(-73, -43, 73, -43, 1.4)
    k.seg(-73, -40.4, 73, -40.4, 0.7)
    // Plate, edge on
    let edge: [Pt] = pts([-96, -1.4, -93, -2.8, 93, -2.8, 96, -1.4, 90, 5.8, -90, 5.8])
    k.rim(shut(edge), 1.5)
    k.only(inside(edge))
    k.hatch(k.rows(-1, 6, 2.1, { (y: CGFloat) -> [Pt] in pts([-96, y, 96, y]) }), { (x: CGFloat, y: CGFloat) -> CGFloat in metal(x / 96) }, 2.1)
    k.free()
}

func etchLidFront(_ k: Ink) {
    let cap: [Pt] = pts([-82.6, 9, -82.6, -2.6, -79, -5, -58, -5, -54, -10, 54, -10, 58, -5, 79, -5, 82.6, -2.6, 82.6, 9])
    k.rim(shut(cap), 1.5)
    k.only(inside(cap))
    k.hatch(staves(k, 82.6, 82.6, -10, 9, 3), { (x: CGFloat, y: CGFloat) -> CGFloat in metal(x / 82.6) * 0.95 }, 3)
    k.free()
    k.seg(-79, -5, 79, -5, 1)
    let knob: [Pt] = pts([-3, -10, -3, -14, -11, -17, -12, -24, -6, -28, 6, -28, 12, -24, 11, -17, 3, -14, 3, -10])
    k.rim(shut(knob), 1.4)
    k.only(inside(knob))
    k.hatch(staves(k, 13, 13, -28, -10, 2.4), { (x: CGFloat, y: CGFloat) -> CGFloat in 0.55 + metal(x / 13) * 0.5 }, 2.4)
    k.free()
}

func etchGlassFront(_ k: Ink) {
    k.seg(-76, -glassH, 76, -glassH, 1.3)
    k.rim(pts([-76, -glassH, -58, 0, 58, 0, 76, -glassH]), 1.9)
    let foot: CGFloat = innerR(glassFloor)
    k.seg(-foot, glassFloor, foot, glassFloor, 1.1)
    k.hatch(staves(k, glassR(glassFloor), 58, glassFloor, 0, 4), { (x: CGFloat, y: CGFloat) -> CGFloat in metal(x / 58) * 0.6 }, 4)
}

/// Light on the wall of the glass. It stops above the coffee.
func etchShine(_ k: Ink) {
    let lights: [[CGFloat]] = [[0.67, 1], [0.74, 0.7], [0.86, 0.8]]
    for light in lights {
        k.line(pts([light[0] * 73, -glassH + 12, light[0] * 56, glassFloor]), light[1], 0.12)
    }
}

func offStrip(_ x: CGFloat, _ y: CGFloat) -> Bool {
    let u: CGFloat = x / innerR(y)
    return u < 0.63 || u > 0.71
}

/// Brewed coffee behind whole glass, with a strip of light.
func etchPoolFront(_ k: Ink) {
    k.only(offStrip)
    k.hatch(k.rows(glassFloor - 100, glassFloor, 2.9, { (y: CGFloat) -> [Pt] in pts([-innerR(y), y, innerR(y), y]) }), { (x: CGFloat, y: CGFloat) -> CGFloat in 0.86 + liquid(x / innerR(y)) * 0.6 }, 2.9)
    k.free()
}

/// One falling drop, point up. The origin is the centre of its round end.
func dropShape(_ r: CGFloat) -> [Pt] {
    let tip: CGFloat = r * -2.5
    let neck: CGFloat = r * -1.3
    let side: CGFloat = r * -0.8
    let thin: CGFloat = r * 0.25
    let right: [Pt] = bend([0, tip, thin, neck, r, side, r, 0])
    return joined([right, arcPts(0, 0, r, r, 0, pi), backwards(mirror(right))])
}

func etchDrop(_ k: Ink, _ r: CGFloat) {
    let shape: [Pt] = dropShape(r)
    k.rim(shape, 1.2)
    k.only(inside(shape))
    k.hatch(k.rows(-r * 2, r, 2.1, { (y: CGFloat) -> [Pt] in pts([-r, y, r, y]) }), { (x: CGFloat, y: CGFloat) -> CGFloat in clamp(x / r + 0.62, 0, 1) * 0.95 }, 2.1)
    k.free()
}

// MARK: From above

/// Plate and rim, turned on a lathe, inside a dial that counts the bloom.
func etchPlan(_ k: Ink) {
    k.rim(ring(0, 0, 94, 94), 1.8)
    k.rim(ring(0, 0, 90, 90), 0.7)
    k.rim(ring(0, 0, 76.5, 76.5), 1.9)
    k.rim(ring(0, 0, 71, 71), 1.1)
    k.hatch(k.rows(79, 90, 3.2, { (r: CGFloat) -> [Pt] in ring(0, 0, r, r) }), { (x: CGFloat, y: CGFloat) -> CGFloat in 0.36 - 0.6 * cosine(2 * (angleOf(y, x) - 0.9)) }, 3.2)
    k.rim(ring(0, 0, 102, 102), 0.8)
    k.rim(ring(0, 0, 112, 112), 1.4)
    for i in 0..<80 {
        let a: CGFloat = CGFloat(i) / 80 * tau - pi / 2
        let far: CGFloat = i % 10 == 0 ? 112 : 107
        k.seg(cosine(a) * 102, sine(a) * 102, cosine(a) * far, sine(a) * far, i % 10 == 0 ? 1.6 : 0.8)
    }
}

/// Wet coffee: rings that swirl out from the fall of water.
func etchSwirl(_ k: Ink) {
    k.only(inEllipse(0, 0, 70.6, 70.6))
    k.hatch(k.rows(2, 128, 2.75, { (q: CGFloat) -> [Pt] in swirlRing(q) }), swirlTone, 2.75)
    k.free()
}

func swirlRing(_ q: CGFloat) -> [Pt] {
    let t: CGFloat = clamp(q / 70, 0, 1)
    return ring(lerp(-11.2, 0, t), lerp(16.5, 0, t), q, q)
}

func swirlTone(_ x: CGFloat, _ y: CGFloat) -> CGFloat {
    let dx: CGFloat = x + 11.2
    let dy: CGFloat = y - 16.5
    let turn: CGFloat = angleOf(dy, dx) * 3 + distance(dx, dy) * 0.09
    return 0.6 + 0.24 * sine(turn) + (distance(x, y) > 62 ? 0.18 : 0)
}

/// Dry coffee from above.
func etchDry(_ k: Ink) {
    k.only(inEllipse(0, 0, 70, 70))
    k.stipple(-72, -72, 144, 144, { (x: CGFloat, y: CGFloat) -> CGFloat in 0.62 + distance(x, y) / 260 }, 2.7, 0.55, 1.2)
    k.free()
}

// MARK: Small things

/// A compass star: every point has a light and a dark side.
func etchStar(_ k: Ink, _ r: CGFloat, _ full: Bool) {
    var p: [Pt] = []
    for i in 0..<10 {
        let a: CGFloat = -pi / 2 + CGFloat(i) * pi / 5
        let q: CGFloat = i % 2 == 0 ? r : r * 0.42
        p.append(Pt(x: cosine(a) * q, y: sine(a) * q))
    }
    k.wander = 0
    k.rim(shut(p), full ? 1.3 : 1)
    if !full { return }
    for i in 0..<5 {
        k.fill([Pt(x: 0, y: 0), p[i * 2], p[(i * 2 + 1) % 10]])
    }
}

func etchEye(_ k: Ink) {
    k.wander = 0
    k.rim(shut(joined([arcPts(0, 12, 21, 21, pi * 1.22, pi * 1.78), arcPts(0, -12, 21, 21, pi * 0.22, pi * 0.78)])), 1.5)
    k.rim(ring(0, 0, 6, 6), 1.3)
    k.fill(ring(0, 0, 3, 3))
}

func etchCog(_ k: Ink) {
    var teeth: [Pt] = []
    for i in 0..<64 {
        let a: CGFloat = CGFloat(i) / 64 * tau
        let r: CGFloat = i % 8 < 4 ? 14 : 10.6
        teeth.append(Pt(x: cosine(a) * r, y: sine(a) * r))
    }
    k.wander = 0
    k.rim(shut(teeth), 1.4)
    k.rim(ring(0, 0, 5, 5), 1.4)
}

func etchLock(_ k: Ink) {
    k.wander = 0
    k.rim(shut(box(-9, -2, 18, 14)), 1.5)
    k.rim(joined([pts([-6, -2, -6, -8]), arcPts(0, -8, 6, 7, pi, tau), pts([6, -2])]), 1.5)
    k.fill(ring(0, 4, 2, 2))
    k.seg(0, 4, 0, 8.5, 1.4)
}

func etchBack(_ k: Ink) {
    k.wander = 0
    k.rim(pts([6, -12, -6, 0, 6, 12]), 2.2)
}

/// A round bowl with something in it.
func etchBowl(_ k: Ink) {
    let g: CGFloat = 2.4
    let bowl: [Pt] = arcPts(0, 0, 25, 24, 0, pi)
    k.rim(ring(0, 0, 25, 8), 1.3)
    k.rim(bowl, 1.7)
    k.only(both(inside(bowl), outside(inEllipse(0, 0, 25, 8))))
    k.hatch(k.rows(0, 24, g, { (y: CGFloat) -> [Pt] in arcPts(0, y, 25, 8, pi, 0) }), { (x: CGFloat, y: CGFloat) -> CGFloat in metal(x / 25) }, g)
    k.free()
}

func etchFolds(_ k: Ink) {
    k.stroke(arcPts(0, 0, 14, 4.4, 0, 5), { (t: CGFloat, x: CGFloat, y: CGFloat) -> CGFloat in 1.6 * sine(t * pi) })
    k.stroke(arcPts(0, -0.6, 6, 1.8, 2, 7), { (t: CGFloat, x: CGFloat, y: CGFloat) -> CGFloat in 1.4 * sine(t * pi) })
}

/// Icon for an ingredient, about 60 units square, centred on the origin.
func etchJar(_ k: Ink, _ kind: Ingredient) {
    let g: CGFloat = 2.4
    switch kind {
    case .condensedMilk:
        let wall: [Pt] = joined([arcPts(0, -20, 21, 6.5, pi, tau), arcPts(0, 20, 21, 6.5, 0, pi)])
        k.rim(ring(0, -20, 21, 6.5), 1.2)
        k.seg(-21, -20, -21, 20, 1.2)
        k.seg(21, -20, 21, 20, 1.6)
        k.rim(arcPts(0, 20, 21, 6.5, pi, 0), 1.6)
        k.only(both(inside(wall), outside(inEllipse(0, -20, 21, 6.5))))
        k.hatch(k.rows(-20, -10, g, { (y: CGFloat) -> [Pt] in front(y, 21, 6.5) }), { (x: CGFloat, y: CGFloat) -> CGFloat in 0.2 + metal(x / 21) * 0.8 }, g)
        k.hatch(k.rows(12, 21, g, { (y: CGFloat) -> [Pt] in front(y, 21, 6.5) }), { (x: CGFloat, y: CGFloat) -> CGFloat in 0.2 + metal(x / 21) * 0.8 }, g)
        k.rim(front(-10, 21, 6.5), 0.9)
        k.rim(front(11, 21, 6.5), 0.9)
        k.free()
        k.rim(ring(0, 6, 5.6, 5.6), 0.9)
        k.at(0, 7.5, 1, 0)
        etchDrop(k, 2.6)
        k.back()
        k.rim(ring(8, -21, 3, 1.4), 1)
    case .ice:
        let cubes: [[CGFloat]] = [[8, -12, 9, 0.35], [-9, -8, 9.5, -0.3]]
        for c in cubes {
            let h: CGFloat = c[2]
            k.at(c[0], c[1], 1, c[3])
            k.rim(shut(box(-h, -h, h * 2, h * 2)), 1.1)
            k.only(inside(box(-h, -h, h * 2, h * 2)))
            k.hatch(k.rules(h * 0.3, -h, h * 0.7, h * 2, pi / 2, g), { (x: CGFloat, y: CGFloat) -> CGFloat in x > h * 0.3 ? 0.34 : 0 }, g)
            k.seg(h * 0.3, -h, h * 0.3, h, 0.7)
            k.free()
            k.back()
        }
        let bowl: [Pt] = arcPts(0, 4, 25, 20, 0, pi)
        k.seg(-25, 4, 25, 4, 1.5)
        k.rim(bowl, 1.7)
        k.only(inside(bowl))
        k.hatch(k.rows(6, 24, g, { (y: CGFloat) -> [Pt] in arcPts(0, y, 26, 4, pi, 0) }), { (x: CGFloat, y: CGFloat) -> CGFloat in metal(x / 25) }, g)
        k.free()
    case .sugar:
        let pot: [Pt] = pts([-19, -8, -22, 8, -14, 24, 14, 24, 22, 8, 19, -8])
        k.rim(shut(pot), 1.4)
        k.only(inside(pot))
        k.hatch(k.rows(-6, 26, g, { (y: CGFloat) -> [Pt] in arcPts(0, y, 24, 4, pi, 0) }), { (x: CGFloat, y: CGFloat) -> CGFloat in metal(x / 23) * 0.8 }, g)
        k.free()
        let heap: [Pt] = arcPts(0, -8, 17, 15, pi, tau)
        k.rim(heap, 1.1)
        k.only(inside(heap))
        k.stipple(-18, -24, 36, 17, { (x: CGFloat, y: CGFloat) -> CGFloat in 0.18 + x / 60 }, 3, 0.45, 1.1)
        k.free()
    case .freshMilk:
        let bottle: [Pt] = pts([-7, -27, 7, -27, 7, -14, 14, -3, 14, 25, -14, 25, -14, -3, -7, -14])
        k.rim(shut(bottle), 1.4)
        k.seg(-14, 0, 14, 0, 0.9)
        k.rim(shut(box(-8, -31, 16, 5)), 1.2)
        k.only(inside(bottle))
        k.hatch(staves(k, 14, 14, 0, 25, g), { (x: CGFloat, y: CGFloat) -> CGFloat in metal(x / 14) * 0.4 }, g)
        k.free()
    case .saltedCream:
        // Grains of salt over the cream.
        etchBowl(k)
        etchFolds(k)
        let salt: [[CGFloat]] = [[-14, -15, 0.3], [-4, -20, 0.8], [6, -14, 0.2], [15, -19, 1.1]]
        for c in salt {
            k.at(c[0], c[1], 1, c[2])
            k.rim(shut(box(-2.4, -2.4, 4.8, 4.8)), 1)
            k.back()
        }
    case .eggCream:
        // An egg stands behind the bowl.
        k.only(outside(inEllipse(0, 0, 25, 8)))
        k.rim(joined([arcPts(0, -9, 12, 19, pi, tau), pts([12, -7])]), 1.4)
        k.only(both(inEllipse(0, -9, 12, 19), { (x: CGFloat, y: CGFloat) -> Bool in y < 0 }))
        k.stipple(-13, -30, 26, 32, { (x: CGFloat, y: CGFloat) -> CGFloat in 0.12 + x / 20 }, 2.6, 0.45, 1)
        k.free()
        k.free()
        etchBowl(k)
        etchFolds(k)
    case .coconutCream:
        // Half a coconut: a thick white wall and a rough shell.
        let shell: [Pt] = arcPts(0, -5, 26, 29, 0, pi)
        k.rim(ring(0, -5, 26, 11), 1.5)
        k.rim(ring(0, -5, 21, 8), 1)
        k.rim(shell, 1.8)
        k.only(both(inside(shell), outside(inEllipse(0, -5, 26, 11))))
        k.hatch(k.rules(-28, -5, 56, 32, 0.5, 2.6), { (x: CGFloat, y: CGFloat) -> CGFloat in 0.42 + metal(x / 26) * 0.5 }, 2.6)
        k.hatch(k.rules(-28, -5, 56, 32, -0.5, 3.6), { (x: CGFloat, y: CGFloat) -> CGFloat in 0.12 + metal(x / 26) * 0.3 }, 3.6)
        k.free()
        k.at(0, -4, 0.9, 0)
        etchFolds(k)
        k.back()
    case .yogurt:
        // A small glass pot with a paper cover.
        let pot: [Pt] = pts([-16, -14, -19, 22, 19, 22, 16, -14])
        k.rim(shut(pot), 1.5)
        k.only(inside(pot))
        k.hatch(k.rows(8, 24, g, { (y: CGFloat) -> [Pt] in arcPts(0, y, 19, 3, pi, 0) }), { (x: CGFloat, y: CGFloat) -> CGFloat in 0.12 + metal(x / 19) * 0.7 }, g)
        k.stipple(-18, -12, 36, 18, { (x: CGFloat, y: CGFloat) -> CGFloat in 0.08 + x / 90 }, 3.4, 0.45, 0.9)
        k.free()
        k.rim(arcPts(0, 7, 18, 3, pi, 0), 0.9)
        k.rim(shut(pts([-19, -14, -16, -23, 16, -23, 19, -14])), 1.4)
        k.only(inside(pts([-19, -14, -16, -23, 16, -23, 19, -14])))
        k.hatch(staves(k, 16, 19, -23, -14, g), { (x: CGFloat, y: CGFloat) -> CGFloat in metal(x / 18) * 0.7 }, g)
        k.free()
        k.seg(-19, -11, 19, -11, 0.9)
    case .avocado:
        // Cut in half, with its stone.
        k.at(0, 0, 1, 0.35)
        let skin: [Pt] = joined([
            bend([0, -28, 13, -27, 13, -8, 20, 4]), bend([20, 4, 27, 20, 13, 28, 0, 28]),
            bend([0, 28, -13, 28, -27, 20, -20, 4]), bend([-20, 4, -13, -8, -13, -27, 0, -28]),
        ])
        k.rim(skin, 2)
        k.at(0, 1, 0.86, 0)
        k.rim(skin, 0.9)
        k.back()
        k.only(both(inside(skin), outside(inEllipse(0, 9, 11, 11.5))))
        k.stipple(-26, -28, 52, 58, { (x: CGFloat, y: CGFloat) -> CGFloat in distance(x / 24, (y - 4) / 30) * 0.42 }, 2.8, 0.45, 0.9)
        k.free()
        k.rim(ring(0, 9, 11, 11.5), 1.4)
        k.only(inEllipse(0, 9, 11, 11.5))
        k.hatch(k.rows(-4, 22, 2.2, { (y: CGFloat) -> [Pt] in arcPts(0, y, 12, 4, pi, 0) }), { (x: CGFloat, y: CGFloat) -> CGFloat in 0.25 + clamp((x + 5) / 12, 0, 1) * 0.7 }, 2.2)
        k.free()
        k.back()
    case .iceCream:
        // One scoop in a footed cup.
        k.only({ (x: CGFloat, y: CGFloat) -> Bool in y < 2 })
        k.rim(ring(0, -6, 18, 17), 1.4)
        k.only(inEllipse(0, -6, 18, 17))
        k.stipple(-18, -24, 36, 28, { (x: CGFloat, y: CGFloat) -> CGFloat in power(clamp(distance((x + 7) / 28, (y + 14) / 26), 0, 1), 1.5) }, 2.8, 0.45, 1)
        k.free()
        k.free()
        let cup: [Pt] = joined([pts([-25, 2]), bend([-25, 2, -20, 18, -8, 20, -3, 21]), pts([-3, 25, 3, 25, 3, 21]), bend([3, 21, 8, 20, 20, 18, 25, 2])])
        k.rim(shut(cup), 1.5)
        k.only(inside(cup))
        k.hatch(k.rows(3, 26, g, { (y: CGFloat) -> [Pt] in arcPts(0, y, 26, 3, pi, 0) }), { (x: CGFloat, y: CGFloat) -> CGFloat in metal(x / 25) * 0.9 }, g)
        k.free()
        k.seg(-12, 26, 12, 26, 2)
    }
}

// MARK: The pictures that the stage uses

/// A picture that is engraved once. The box is in the drawing's own units.
struct Etching {
    var name: String
    var x: CGFloat
    var y: CGFloat
    var w: CGFloat
    var h: CGFloat
    /// Size on the page. It decides how close the lines are.
    var s: CGFloat
    /// Printed light, for a dark ground.
    var pale: Bool
}

func stageEtchings() -> [Etching] {
    return [
        Etching(name: "phin", x: -98, y: -136, w: 196, h: 180, s: 1.56, pale: false),
        Etching(name: "well", x: -73, y: -33, w: 146, h: 66, s: 1.56, pale: false),
        Etching(name: "bed", x: -73, y: -33, w: 146, h: 66, s: 1.56, pale: false),
        Etching(name: "ladle", x: -4, y: -32, w: 204, h: 66, s: 1.34, pale: false),
        Etching(name: "heap", x: 0, y: -18, w: 70, h: 30, s: 1.34, pale: false),
        Etching(name: "phin-lid", x: -98, y: -138, w: 196, h: 182, s: 1.5, pale: false),
        Etching(name: "lid", x: -80, y: -42, w: 160, h: 82, s: 0.62, pale: false),
        Etching(name: "glass", x: -79, y: -235, w: 158, h: 259, s: 1.6, pale: false),
        Etching(name: "shade", x: -20, y: -18, w: 200, h: 48, s: 1.6, pale: false),
        Etching(name: "milk", x: -78, y: -124, w: 156, h: 160, s: 1.6, pale: false),
        Etching(name: "cream", x: -78, y: -124, w: 156, h: 160, s: 1.6, pale: false),
        Etching(name: "egg", x: -78, y: -124, w: 156, h: 160, s: 1.6, pale: false),
        Etching(name: "cross", x: -78, y: -124, w: 156, h: 160, s: 1.6, pale: false),
        Etching(name: "cube", x: -16, y: -16, w: 32, h: 32, s: 1.6, pale: false),
        Etching(name: "ice-cream", x: -42, y: -38, w: 84, h: 76, s: 1.6, pale: false),
        Etching(name: "kettle", x: -4, y: -92, w: 184, h: 162, s: 0.9, pale: false),
        Etching(name: "cut", x: -98, y: -108, w: 196, h: 123, s: 1.06, pale: false),
        Etching(name: "pack", x: -74, y: -77, w: 148, h: 74, s: 1.06, pale: false),
        Etching(name: "press", x: -70, y: -34, w: 140, h: 40, s: 1.06, pale: false),
        Etching(name: "plan", x: -114, y: -114, w: 228, h: 228, s: 1.06, pale: false),
        Etching(name: "swirl", x: -72, y: -72, w: 144, h: 144, s: 1.06, pale: false),
        Etching(name: "dry", x: -72, y: -72, w: 144, h: 144, s: 1.06, pale: false),
        // The drip: the left half is cut open and prints light, the right is whole.
        Etching(name: "half-glass", x: -79, y: -208, w: 79, h: 210, s: 1.6, pale: true),
        Etching(name: "half-cut", x: -98, y: -108, w: 98, h: 123, s: 1.6, pale: true),
        Etching(name: "half-pack", x: -74, y: -77, w: 74, h: 74, s: 1.6, pale: true),
        Etching(name: "half-press", x: -70, y: -34, w: 70, h: 40, s: 1.6, pale: true),
        Etching(name: "half-lid", x: -86, y: -32, w: 86, h: 44, s: 1.6, pale: true),
        Etching(name: "half-pool", x: -72, y: -118, w: 72, h: 106, s: 1.6, pale: true),
        Etching(name: "half-drop", x: -7, y: -15, w: 7, h: 22, s: 1.6, pale: true),
        Etching(name: "whole-glass", x: 0, y: -208, w: 79, h: 210, s: 1.6, pale: false),
        Etching(name: "whole-shine", x: 0, y: -208, w: 79, h: 210, s: 1.6, pale: false),
        Etching(name: "whole-phin", x: 0, y: -106, w: 98, h: 114, s: 1.6, pale: false),
        Etching(name: "whole-lid", x: 0, y: -32, w: 86, h: 44, s: 1.6, pale: false),
        Etching(name: "whole-pool", x: 0, y: -118, w: 72, h: 106, s: 1.6, pale: false),
        Etching(name: "whole-drop", x: 0, y: -15, w: 7, h: 22, s: 1.6, pale: false),
    ]
}

/// The pieces of a glass, for a small or a large picture on the menu.
func glassEtchings(_ s: CGFloat) -> [Etching] {
    return [
        Etching(name: "glass", x: -79, y: -235, w: 158, h: 259, s: s, pale: false),
        Etching(name: "shade", x: -20, y: -18, w: 200, h: 48, s: s, pale: false),
        Etching(name: "milk", x: -78, y: -124, w: 156, h: 160, s: s, pale: false),
        Etching(name: "cream", x: -78, y: -124, w: 156, h: 160, s: s, pale: false),
        Etching(name: "egg", x: -78, y: -124, w: 156, h: 160, s: s, pale: false),
        Etching(name: "cross", x: -78, y: -124, w: 156, h: 160, s: s, pale: false),
        Etching(name: "cube", x: -16, y: -16, w: 32, h: 32, s: s, pale: false),
        Etching(name: "ice-cream", x: -42, y: -38, w: 84, h: 76, s: s, pale: false),
    ]
}

func etch(_ k: Ink, _ name: String) {
    switch name {
    case "phin": etchPhin(k, false)
    case "well": etchWell(k)
    case "bed": etchBed(k)
    case "ladle": etchScoop(k)
    case "heap": etchHeap(k)
    case "phin-lid": etchPhin(k, true)
    case "lid": etchLid(k)
    case "glass": etchGlass(k, true)
    case "shade": etchShade(k)
    case "milk": etchDots(k, 0.06, 4)
    case "cream": etchDots(k, 0.12, 4)
    case "egg": etchDots(k, 0.3, 2.6)
    case "cross": etchCross(k)
    case "cube": etchCube(k)
    case "ice-cream": etchIceCream(k)
    case "kettle": etchKettle(k)
    case "cut": etchCutPhin(k)
    case "pack": etchPack(k)
    case "press": etchPress(k)
    case "plan": etchPlan(k)
    case "swirl": etchSwirl(k)
    case "dry": etchDry(k)
    case "half-glass": etchCutGlass(k)
    case "half-cut": etchCutPhin(k)
    case "half-pack": etchPack(k)
    case "half-press": etchPress(k)
    case "half-lid": etchCutLid(k)
    case "half-pool": etchCutPool(k)
    case "half-drop": etchDrop(k, 5)
    case "whole-glass": etchGlassFront(k)
    case "whole-shine": etchShine(k)
    case "whole-phin": etchPhinFront(k)
    case "whole-lid": etchLidFront(k)
    case "whole-pool": etchPoolFront(k)
    case "whole-drop": etchDrop(k, 5)
    default: return
    }
}
