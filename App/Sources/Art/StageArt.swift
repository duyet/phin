import Foundation
import PhinCore

// The whole picture for one moment, on two sheets. The ground is flat colour, squared
// paper and words: it stands still, so it is drawn only when `Ground` changes. The ink
// lies over it on a clear sheet of its own, and is drawn on every frame. What `clear` cuts
// out of the ink shows the ground. The dense engraving is stamped from pictures that
// ArtStore makes once; only what really moves, such as water and drops, is drawn as lines.
//
// Places are the ones of the design, on a page 390 wide and 844 high.

let paper: Shade = hex(0xF1E9D8)
let dark: Shade = hex(0x231712)
let chalk: Shade = hex(0xF4ECDB)
let milk: Shade = hex(0xEFC85C)
let leaf: Shade = hex(0x7FAE8F)
let copper: Shade = hex(0x9C3412)
let gridLine: Shade = hex(0xD6CBB4)

/// Top of the dark bar with the hint, as a share of the height of the screen.
let barShare: CGFloat = 752 / 844

/// Sizes for one screen. The stage is laid out on a view 390 wide or 640 high.
final class StageFrame {
    let unit: CGFloat
    let vw: CGFloat
    let vh: CGFloat
    let cx: CGFloat
    /// Size of the things on the table, for touches.
    let k: CGFloat
    /// Where the glass stands, for touches.
    let base: CGFloat
    /// Size of the drawings.
    let q: CGFloat
    /// Top of the hint bar.
    let bar: CGFloat
    /// Top of the jars, when they are out.
    let tray: CGFloat

    /// `trayPoints` is the height of the row of jars on the screen.
    init(width: CGFloat, height: CGFloat, safeBottom: CGFloat, trayPoints: CGFloat) {
        self.unit = max(0.1, min(width / 390, height / 640))
        self.vw = width / self.unit
        self.vh = height / self.unit
        self.cx = self.vw / 2
        self.k = clamp(self.vh / 844, 0.76, 1.08)
        self.base = self.vh * 0.785 - safeBottom / self.unit * 0.35
        self.q = min(self.vh / 844, 1.06)
        self.bar = self.vh * barShare
        self.tray = self.bar - trayPoints / self.unit
    }

    /// From points on the screen to stage units.
    func stageX(_ x: CGFloat, _ st: Stage) -> CGFloat {
        return (x / self.unit - self.cx) / st.zoom / self.k
    }

    func stageY(_ y: CGFloat, _ st: Stage) -> CGFloat {
        let fy: CGFloat = self.base + st.focusY * self.k
        return ((y / self.unit - fy) / st.zoom + fy - self.base) / self.k
    }

    /// A height on the page of the design.
    func y(_ y: CGFloat) -> CGFloat {
        return y * self.vh / 844
    }

    /// Puts the origin of the stage, the foot of the glass, on the page.
    func place(_ p: Pen, _ y: CGFloat, _ size: CGFloat) {
        p.translate(self.cx, y)
        p.scale(size * self.q, size * self.q)
    }
}

/// Everything that the ground depends on. While two of these are equal the ground looks the same.
struct Ground: Equatable {
    var scene: Act
    var oldScene: Act
    /// How far the new drawing has been pulled over the old one.
    var pulled: CGFloat
    var calm: Bool
    /// Drops that have landed.
    var drops: Int
    /// Heights of the blocks behind the glass. They come to rest in steps too small to see.
    var toStir: CGFloat
    var toServed: CGFloat
}

func groundNow(_ st: Stage) -> Ground {
    let t: CGFloat = pulledOver(st)
    let fine: CGFloat = 4096
    return Ground(
        scene: st.calm && t < 1 ? st.oldScene : st.scene,
        oldScene: st.oldScene,
        pulled: st.calm && t < 1 ? 0 : t,
        calm: st.calm,
        drops: dropsDone(st),
        toStir: (st.toStir * fine).rounded() / fine,
        toServed: (st.toServed * fine).rounded() / fine
    )
}

/// How far the new drawing has replaced the one before it, from 0 to 1.
func pulledOver(_ st: Stage) -> CGFloat { return clamp(st.sceneTime / 0.45, 0, 1) }

/// The lower sheet. `guides` is false in the clean view.
func drawGround(_ p: Pen, _ st: Stage, _ f: StageFrame, _ guides: Bool) {
    p.save()
    p.scale(f.unit, f.unit)
    let t: CGFloat = pulledOver(st)
    if t >= 1 {
        drawSceneGround(p, st, f, guides, st.scene)
    } else {
        drawSceneGround(p, st, f, guides, st.oldScene)
        if !st.calm {
            clipPart(p, st, f, t, true)
            drawSceneGround(p, st, f, guides, st.scene)
        }
    }
    p.restore()
}

/// The upper sheet. It starts clear.
func drawInk(_ p: Pen, _ st: Stage, _ f: StageFrame, _ guides: Bool) {
    p.save()
    p.scale(f.unit, f.unit)
    let t: CGFloat = pulledOver(st)
    if t >= 1 {
        drawSceneInk(p, st, f, guides, st.scene)
    } else if st.calm {
        // The new drawing fades in with its own ground.
        drawSceneInk(p, st, f, guides, st.oldScene)
        p.alpha(t)
        drawSceneGround(p, st, f, guides, st.scene)
        p.layer({ (sheet: Pen) -> Void in drawSceneInk(sheet, st, f, guides, st.scene) })
    } else {
        p.save()
        clipPart(p, st, f, t, false)
        drawSceneInk(p, st, f, guides, st.oldScene)
        p.restore()
        clipPart(p, st, f, t, true)
        drawSceneInk(p, st, f, guides, st.scene)
    }
    p.restore()
}

/// The new drawing comes in behind a hard edge, like a sheet pulled across. Keeps to its
/// part of the page, or to what is left of the old one.
func clipPart(_ p: Pen, _ st: Stage, _ f: StageFrame, _ t: CGFloat, _ fresh: Bool) {
    let e: CGFloat = smooth(0, 1, t)
    if st.scene == .pour {
        p.rect(0, fresh ? f.vh * (1 - e) : 0, f.vw, fresh ? f.vh : f.vh * (1 - e))
    } else if st.scene == .drip {
        p.rect(fresh ? 0 : f.vw * e, 0, fresh ? f.vw * e : f.vw, f.vh)
    } else {
        p.rect(fresh ? f.vw * (1 - e) : 0, 0, fresh ? f.vw : f.vw * (1 - e), f.vh)
    }
    p.clip()
}

func drawSceneGround(_ p: Pen, _ st: Stage, _ f: StageFrame, _ guides: Bool, _ scene: Act) {
    switch scene {
    case .scoop:
        block(p, 0, 0, f.vw, f.vh, paper)
        grid(p, f, f.cx, f.vh)
        block(p, f.cx, 0, f.vw - f.cx, f.y(560), milk)
        if guides { drawScale(p, st, f) }
    case .pour:
        block(p, 0, 0, f.vw, f.vh, paper)
        grid(p, f, f.vw, f.y(474))
        block(p, 0, f.y(474), f.vw, f.vh, leaf)
        drawProjection(p, f)
    case .drip:
        block(p, 0, 0, f.cx, f.vh, dark)
        block(p, f.cx, 0, f.vw - f.cx, f.vh, milk)
        if guides { drawNames(p, st, f) }
    default:
        drawGlassGround(p, st, f, scene)
    }
}

func drawSceneInk(_ p: Pen, _ st: Stage, _ f: StageFrame, _ guides: Bool, _ scene: Act) {
    p.save()
    switch scene {
    case .scoop:
        p.save()
        drawScooping(p, st, f)
        p.restore()
        if guides { drawMeasure(p, st, f) }
    case .pour:
        p.save()
        p.rect(f.cx - 124 * f.q, f.y(452), 248 * f.q, f.y(612) - f.y(452) + 124 * f.q)
        p.clip()
        drawFromAbove(p, st, f, guides)
        p.restore()
        p.save()
        p.rect(f.cx - 195 * f.q, 0, 540 * f.q, f.y(452) + 24 * f.q)
        p.clip()
        drawPouring(p, st, f)
        p.restore()
        if guides { drawLevels(p, st, f) }
        if st.session.step != .drip { drawRestingLid(p, st, f) }
    case .drip:
        p.save()
        p.rect(f.cx - 170 * f.q, 0, 170 * f.q, f.vh)
        p.clip()
        drawCutHalf(p, st, f)
        p.restore()
        p.save()
        p.rect(f.cx, 0, 170 * f.q, f.vh)
        p.clip()
        drawWholeHalf(p, st, f)
        p.restore()
    default:
        drawGlassScene(p, st, f, scene)
    }
    p.restore()
}

func block(_ p: Pen, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ shade: Shade) {
    p.rect(x, y, w, h)
    p.fill(shade)
}

/// Squared paper from the top left corner.
func grid(_ p: Pen, _ f: StageFrame, _ w: CGFloat, _ h: CGFloat) {
    let step: CGFloat = 19.5 * f.q
    p.begin()
    // Counted from the middle, so that the axis of the drawing falls on a line.
    var x: CGFloat = f.cx - (f.cx / step).rounded(.down) * step
    while x < w {
        p.move(x, 0)
        p.line(x, h)
        x += step
    }
    var y: CGFloat = step
    while y < h {
        p.move(0, y)
        p.line(w, y)
        y += step
    }
    p.stroke(gridLine, 0.7)
}

/// A straight line whose width is in page units at the scale `s`.
func hair(_ p: Pen, _ x0: CGFloat, _ y0: CGFloat, _ x1: CGFloat, _ y1: CGFloat, _ width: CGFloat, _ s: CGFloat, _ shade: Shade) {
    p.begin()
    p.move(x0, y0)
    p.line(x1, y1)
    p.stroke(shade, width / s)
}

func trace(_ p: Pen, _ points: [Pt]) {
    p.begin()
    for i in 0..<points.count {
        if i == 0 {
            p.move(points[i].x, points[i].y)
        } else {
            p.line(points[i].x, points[i].y)
        }
    }
}

// MARK: Scoop

func drawScooping(_ p: Pen, _ st: Stage, _ f: StageFrame) {
    let s: CGFloat = 1.56
    f.place(p, f.y(548) + 205 * s * f.q, s)
    // The glass shows under the plate.
    p.save()
    p.rect(-120, -205, 240, 240)
    p.clip()
    hair(p, -76, -glassH, -58, 0, 1.4, s, dark)
    hair(p, 76, -glassH, 58, 0, 2, s, dark)
    p.restore()
    p.save()
    p.translate(0, -205)
    p.ell(0, 0, 94, 39.5)
    p.clear()
    p.stamp("phin")
    p.translate(0, -wallH)
    p.ell(0, 0, 70.4, 30.4)
    p.clip()
    p.stamp("well")
    let bed: CGFloat = st.bedDepth()
    p.ell(0, bed, 70, 30.5)
    p.clear()
    if st.session.grounds > 0.01 {
        p.translate(0, bed)
        p.stamp("bed")
    }
    p.restore()
    p.save()
    p.translate(st.scoopX - 8, st.scoopY + 12)
    p.rotate(st.scoopTilt)
    p.scale(0.86, 0.86)
    trace(p, scoopShape())
    p.close()
    p.clear()
    p.stamp("ladle")
    let load: CGFloat = clamp(1 - CGFloat(st.session.grounds) * 0.7, 0, 1)
    p.translate(0, 1)
    p.scale(1, load)
    p.stamp("heap")
    p.restore()
    p.begin()
    for grain in st.grains {
        // Grains disappear behind the near rim of the phin.
        if grain.y > st.scoopY + 16 && grain.y < openY + openRY - 6 {
            let x: CGFloat = grain.x * 0.6 - 5
            p.oval(x, grain.y, grain.r * 0.55, grain.r * 0.55)
            p.oval(x + sine(grain.r * 90) * 4, grain.y - 5, grain.r * 0.4, grain.r * 0.4)
            p.oval(x + sine(grain.r * 50) * 4, grain.y + 6, grain.r * 0.32, grain.r * 0.32)
        }
    }
    p.fill(dark)
}

/// Puts the foot of the measure at the origin.
func placeMeasure(_ p: Pen, _ f: StageFrame) {
    p.translate(f.cx - 167 * f.q, f.y(548) + 12 * f.q)
    p.scale(f.q, f.q)
}

let measureHeight: CGFloat = 160

/// A measure beside the drawing, with copper for where to stop.
func drawScale(_ p: Pen, _ st: Stage, _ f: StageFrame) {
    p.save()
    placeMeasure(p, f)
    let h: CGFloat = measureHeight
    hair(p, 0, 0, 0, -h, 1.2, 1, dark)
    for i in 0..<11 {
        let y: CGFloat = CGFloat(i) * h / -10
        let long: Bool = i % 5 == 0
        hair(p, 0, y, long ? 11 : 6, y, long ? 1.3 : 0.8, 1, dark)
    }
    pointer(p, 14, CGFloat(st.session.groundsGoal) * -h, 13)
    p.restore()
}

/// Black on the measure for what is there.
func drawMeasure(_ p: Pen, _ st: Stage, _ f: StageFrame) {
    p.save()
    placeMeasure(p, f)
    let value: CGFloat = CGFloat(st.session.grounds) * measureHeight
    block(p, -6, -value, 6, value, dark)
    p.restore()
}

/// A small copper arrow with its tip at (x, y).
func pointer(_ p: Pen, _ x: CGFloat, _ y: CGFloat, _ length: CGFloat) {
    p.begin()
    p.move(x, y)
    p.line(x + length, y - 6)
    p.line(x + length, y + 6)
    p.close()
    p.fill(copper)
}

// MARK: Bloom and fill

let pourSize: CGFloat = 1.06

/// Height of the foot of the glass on the page while water is poured.
func pourBase(_ f: StageFrame) -> CGFloat { return f.y(452) + 200 * pourSize * f.q }

/// The phin cut open. Its chamber opens at the same height as on the stage.
func drawPouring(_ p: Pen, _ st: Stage, _ f: StageFrame) {
    let s: CGFloat = pourSize
    f.place(p, pourBase(f), s)
    p.save()
    p.translate(0, -200)
    let bed: CGFloat = cutTop + st.bedDepth()
    let surface: CGFloat = cutTop + st.waterDepth()
    let water: CGFloat = CGFloat(st.session.water)
    p.stamp("cut")
    p.save()
    p.rect(-80, bed, 160, 120)
    p.clip()
    p.stamp("pack")
    p.restore()
    if water > 0.004 { drawWater(p, surface + sine(st.clock * 13) * st.agitate * 0.4, bed, s, st.clock, false, dark) }
    p.rect(-2.2, bed - 24.4, 4.4, 21)
    p.clear()
    p.save()
    p.translate(0, bed - 3.4)
    p.stamp("press")
    p.restore()
    if st.session.spill > 0 { drawSpill(p, CGFloat(st.session.spill), s) }
    p.restore()

    drawStream(p, st, s)
    if st.kettleX < 275 {
        p.save()
        p.translate(st.kettleX, st.kettleY)
        p.rotate(st.tilt)
        p.scale(0.85, 0.85)
        p.stamp("kettle")
        p.restore()
    }
    drawSteam(p, st, s, dark)
}

/// Water seen from the side: a level line, and broken lines under it.
func drawWater(_ p: Pen, _ y: CGFloat, _ bed: CGFloat, _ s: CGFloat, _ clock: CGFloat, _ half: Bool, _ shade: Shade) {
    hair(p, -cutR(y), y, half ? 0 : cutR(y), y, 1.7, s, shade)
    p.begin()
    var row: CGFloat = 0
    var v: CGFloat = y + 4.6 / s
    while v < bed - 4 {
        let far: CGFloat = cutR(v) - 1.5
        let to: CGFloat = half ? 0 : far
        var x: CGFloat = -far
        var drawn: Bool = false
        while x < to {
            let wave: CGFloat = sine(x * 0.17 + row * 2.4 + clock * 0.5) + 0.5 * sine(x * 0.41 + row)
            let on: Bool = wave > -0.2 + row * 0.035
            if on && !drawn { p.move(x, v) }
            if !on && drawn { p.line(x, v) }
            drawn = on
            x += 1.5
        }
        if drawn { p.line(to, v) }
        row += 1
        v += 4.4 / s
    }
    p.stroke(shade, 0.85 / s)
}

/// Threads of water down the outside when it runs over.
func drawSpill(_ p: Pen, _ spill: CGFloat, _ s: CGFloat) {
    let threads: [[CGFloat]] = [[0, 0, 1.6], [0.12, 4, 1], [0.05, 8, 0.8], [0.3, 13, 0.7]]
    p.begin()
    for thread in threads {
        let run: CGFloat = smooth(thread[0] * 0.5, thread[0] * 0.5 + 0.3, spill)
        if run > 0 {
            for i in 0..<9 {
                let t0: CGFloat = CGFloat(i) / 9
                let t1: CGFloat = min(run, t0 + 0.07 + thread[2] * 0.02)
                if t1 > t0 {
                    for side in 0..<2 {
                        let way: CGFloat = side == 0 ? -1 : 1
                        let x0: CGFloat = lerp(82, 74, t0) + thread[1] * 0.5
                        let x1: CGFloat = lerp(82, 74, t1) + thread[1] * 0.5
                        p.move(way * x0, lerp(cutTop - 2, -6, t0))
                        p.line(way * x1, lerp(cutTop - 2, -6, t1))
                    }
                }
            }
        }
    }
    p.stroke(dark, 1.1 / s)
}

func waterWidth(_ bit: WaterBit, _ st: Stage) -> CGFloat {
    let thin: CGFloat = lerp(1, 0.68, clamp((bit.y - st.kettleY) / 110, 0, 1))
    return bit.w * thin + sine(bit.y * 0.16 - st.clock * 30) * 0.25
}

/// Water from the kettle, drawn as unbroken runs.
func drawStream(_ p: Pen, _ st: Stage, _ s: CGFloat) {
    let surface: CGFloat = openY + st.waterDepth()
    var run: [WaterBit] = []
    p.save()
    p.rect(-400, -900, 800, 900 + surface)
    p.clip()
    for bit in st.stream {
        if bit.starts && run.count > 1 { drawRun(p, st, run, surface, s) }
        if bit.starts { run = [] }
        run.append(bit)
    }
    if st.flow > 0.03 {
        run.append(WaterBit(x: st.kettleX + 1, y: st.kettleY - 2, vx: 0, vy: 0, w: 4 * st.flow + 1, z: 0, starts: false))
    }
    if run.count > 1 { drawRun(p, st, run, surface, s) }
    p.restore()
    p.begin()
    for drop in st.splashes {
        if drop.y < surface { p.oval(drop.x, drop.y, drop.r, drop.r) }
    }
    p.fill(dark)
}

func drawRun(_ p: Pen, _ st: Stage, _ run: [WaterBit], _ surface: CGFloat, _ s: CGFloat) {
    var bits: [WaterBit] = []
    // Carry the foot of the stream right down to the surface.
    if st.landedAgo < 0.06 {
        bits.append(WaterBit(x: run[0].x - 1, y: surface, vx: 0, vy: 0, w: run[0].w, z: 0, starts: false))
    }
    for bit in run {
        if bit.y < surface { bits.append(bit) }
    }
    if bits.count < 2 { return }
    var left: [Pt] = []
    var right: [Pt] = []
    for bit in bits {
        let w: CGFloat = waterWidth(bit, st)
        left.append(Pt(x: bit.x - w, y: bit.y))
        right.append(Pt(x: bit.x + w, y: bit.y))
    }
    trace(p, joined([left, backwards(right)]))
    p.close()
    p.clear()
    trace(p, left)
    p.stroke(dark, 1.3 / s)
    trace(p, right)
    p.stroke(dark, 1.3 / s)
    // Fall lines inside.
    p.begin()
    for i in 0..<(bits.count - 1) {
        let on: Bool = sine(bits[i].y * 0.13 - st.clock * 34) > 0.1
        if on {
            p.move(bits[i].x + bits[i].w * 0.2, bits[i].y)
            p.line(bits[i + 1].x + bits[i + 1].w * 0.2, bits[i + 1].y)
        }
    }
    p.stroke(dark, 0.8 / s)
}

/// Lines of projection join the two views of the phin.
func drawProjection(_ p: Pen, _ f: StageFrame) {
    let s: CGFloat = pourSize
    p.save()
    p.translate(f.cx, f.y(452))
    p.scale(s * f.q, s * f.q)
    p.begin()
    let centre: CGFloat = (f.y(612) - f.y(452)) / s / f.q
    let sides: [CGFloat] = [-94, -75, 75, 94]
    for x in sides {
        var y: CGFloat = 9.4
        while y < centre {
            p.move(x, y)
            p.line(x, min(centre, y + 6.6))
            y += 11.3
        }
    }
    p.stroke(dark, 0.7 / s)
    p.restore()
}

/// The same phin from straight above: the bloom, bubble by bubble.
func drawFromAbove(_ p: Pen, _ st: Stage, _ f: StageFrame, _ guides: Bool) {
    let s: CGFloat = pourSize
    f.place(p, f.y(612), s)
    p.stamp("plan")
    p.save()
    p.ell(0, 0, 70.6, 70.6)
    p.clip()
    p.stamp("dry")
    if st.wet > 0 {
        // The dark, wet part spreads from where the water fell.
        p.ell(-11, 16, st.wet * 96, st.wet * 96)
        p.clear()
        p.clip()
        p.save()
        p.rotate(st.turned)
        p.stamp("swirl")
        p.restore()
    }
    p.restore()
    // Froth of small bubbles round each large one.
    for bubble in st.foam {
        for i in 0..<5 {
            let a: CGFloat = bubble.tone * 40 + CGFloat(i) * 1.7
            let size: CGFloat = bubble.r * (0.24 + 0.09 * CGFloat(i % 3))
            let far: CGFloat = bubble.r * 0.86 + size + CGFloat(i % 2) * 5
            if size > 0.6 { drawBubble(p, bubble.x * 62 + cosine(a) * far, bubble.z * 62 + sine(a) * far, size, s) }
        }
    }
    for bubble in st.foam {
        if bubble.r > 0.4 { drawBubble(p, bubble.x * 62, bubble.z * 62, bubble.r * 0.86, s) }
    }
    // The stem of the press.
    p.ell(0, 0, 7, 7)
    p.clear()
    p.stroke(dark, 1.6 / s)
    p.ell(0, 0, 3, 3)
    p.stroke(dark, 1 / s)
    if st.flow > 0.1 && st.landedAgo < 0.1 {
        let x: CGFloat = st.landX * 62
        let y: CGFloat = st.landZ * 62
        for i in 0..<3 {
            let r: CGFloat = 5 + CGFloat(i) * 4 + sine(st.clock * 23 + CGFloat(i)) * 0.8
            p.ell(x, y, r, r)
            if i == 0 { p.clear() }
            p.stroke(dark, (1.6 - CGFloat(i) * 0.4) / s)
        }
    }
    if guides && st.session.step == .bloom && st.session.water >= BrewSession.bloomMinimum && st.flow < 0.03 {
        // The ring that closes while the coffee blooms.
        let share: CGFloat = clamp(CGFloat(st.session.rest / BrewSession.bloomSeconds), 0, 1)
        p.begin()
        p.arc(0, 0, 109.5, 109.5, -pi / 2, -pi / 2 + tau * share, false)
        p.stroke(dark, 5)
    }
}

func drawBubble(_ p: Pen, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ s: CGFloat) {
    let far: CGFloat = distance(x, y)
    if far + r > 70 { return }
    p.ell(x, y, r, r)
    p.clear()
    p.stroke(dark, (r > 4 ? 1.1 : 0.8) / s)
    if r > 3 {
        p.begin()
        p.arc(x, y, r * 0.62, r * 0.62, 0.1, 1.5, false)
        p.stroke(dark, (r > 5 ? 1.2 : 0.8) / s)
    }
}

/// The levels to pour to, beside the cut phin.
func drawLevels(_ p: Pen, _ st: Stage, _ f: StageFrame) {
    p.save()
    p.translate(f.cx - 195 * f.q, f.y(452))
    p.scale(f.q, f.q)
    let top: CGFloat = (cutTop + lineD) * pourSize
    let bed: CGFloat = (cutTop + st.bedDepth()) * pourSize
    hair(p, 62, top, 112, top, 1, 1, dark)
    hair(p, 74, bed, 112, bed, 1, 1, dark)
    hair(p, 86, bed, 86, top, 1, 1, dark)
    let goal: CGFloat = st.session.step == .bloom ? lerp(bed, top, CGFloat(BrewSession.bloomGoal)) : top
    // It swells for a moment when the water gets there.
    let glow: CGFloat = st.praised ? exp(-(st.clock - st.praisedAt) * 1.4) : 0
    hair(p, 68, goal, 112, goal, 2 + glow * 3, 1, copper)
    pointer(p, 68, goal, -13 - glow * 4)
    p.restore()
}

/// The lid waits on the table. A slow glint invites the tap once there is enough water.
func drawRestingLid(_ p: Pen, _ st: Stage, _ f: StageFrame) {
    p.save()
    p.translate(f.cx + lidHomeX * f.k, f.base + lidHomeY * f.k)
    p.scale(0.62 * f.q, 0.62 * f.q)
    p.ell(0, 3, 77, 33.5)
    p.fill(paper)
    block(p, -77, -5, 154, 8, paper)
    p.ell(0, -5, 77, 33.5)
    p.fill(paper)
    p.stamp("lid")
    if st.session.canPlaceLid && !st.pressing {
        let t: CGFloat = st.clock.truncatingRemainder(dividingBy: 2) / 1.1
        if t < 1 {
            let x: CGFloat = lerp(-120, 120, t)
            p.ell(0, -5, 76, 32.5)
            p.clip()
            p.begin()
            p.move(x - 10, -40)
            p.line(x + 18, -40)
            p.line(x + 4, 30)
            p.line(x - 24, 30)
            p.close()
            p.fill(milk)
        }
    }
    p.restore()
}

// MARK: Drip

let dripSize: CGFloat = 1.6

/// Left of the axis everything is cut open and prints light on dark.
func drawCutHalf(_ p: Pen, _ st: Stage, _ f: StageFrame) {
    let s: CGFloat = dripSize
    f.place(p, f.y(730), s)
    let top: CGFloat = st.liquidTop()
    p.stamp("half-glass")
    if top < glassFloor - 0.6 {
        p.save()
        p.rect(-90, top, 90, 200)
        p.clip()
        p.stamp("half-pool")
        p.restore()
        hair(p, -innerR(top), top, 0, top, 1.8, s, chalk)
    }
    p.save()
    p.translate(0, seatY)
    p.stamp("half-cut")
    let bed: CGFloat = cutTop + st.bedDepth()
    p.save()
    p.rect(-90, bed, 90, 120)
    p.clip()
    p.stamp("half-pack")
    p.restore()
    // The water goes down as the coffee comes through.
    let water: CGFloat = CGFloat(st.session.water) * (1 - CGFloat(st.session.dripped))
    if water > 0.02 {
        let y: CGFloat = lerp(bed, cutTop + lineD, min(1, water))
        drawWater(p, y, bed, s, st.clock * 0.3, true, chalk)
        p.rect(-2.2, bed - 24.4, 4.4, 21)
        p.clear()
    }
    p.save()
    p.translate(0, bed - 3.4)
    p.stamp("half-press")
    p.restore()
    p.save()
    p.translate(0, lidHeight(st))
    p.stamp("half-lid")
    p.restore()
    p.restore()
    drawFalling(p, st, top, s, "half-drop", chalk)
}

/// Right of the axis it is whole and prints dark.
func drawWholeHalf(_ p: Pen, _ st: Stage, _ f: StageFrame) {
    let s: CGFloat = dripSize
    f.place(p, f.y(730), s)
    let top: CGFloat = st.liquidTop()
    p.stamp("whole-glass")
    p.save()
    p.rect(0, -glassH, 90, glassH + top - 3)
    p.clip()
    p.stamp("whole-shine")
    p.restore()
    if top < glassFloor - 0.6 {
        p.save()
        p.rect(0, top, 90, 200)
        p.clip()
        p.stamp("whole-pool")
        p.restore()
        hair(p, 0, top, innerR(top), top, 1.6, s, dark)
    }
    p.save()
    p.translate(0, seatY)
    p.stamp("whole-phin")
    p.translate(0, lidHeight(st))
    p.stamp("whole-lid")
    p.restore()
    drawFalling(p, st, top, s, "whole-drop", dark)
    drawSteam(p, st, s, dark)
}

/// Height of the lid over the plate as it comes down.
func lidHeight(_ st: Stage) -> CGFloat {
    return cutTop - 2.6 - st.lidDrop * 90 - abs(sine(st.lidBounce * 7)) * st.lidBounce * 2
}

/// Drops, the rings they make and the small beads that jump.
func drawFalling(_ p: Pen, _ st: Stage, _ top: CGFloat, _ s: CGFloat, _ name: String, _ shade: Shade) {
    for drop in st.drops {
        p.save()
        p.translate(0, drop.y)
        let size: CGFloat = drop.r / 5
        p.scale(size, size * clamp(drop.vy / 260, 0.8, 1.25))
        p.stamp(name)
        p.restore()
    }
    for ripple in st.rings {
        for i in 0..<3 {
            let t: CGFloat = ripple.age - CGFloat(i) * 0.13
            if t > 0 && t < 1.2 {
                let r: CGFloat = 4 + t * 44
                p.ell(0, top, r, r * 0.13)
                p.stroke(shade, 1.3 * (1 - t / 1.25) / s)
            }
        }
    }
    p.begin()
    for bead in st.beads { p.oval(bead.x, bead.y, bead.r * 0.8, bead.r * 0.8) }
    p.fill(shade)
}

/// The parts by name, and one division for each of the 26 drops.
func drawNames(_ p: Pen, _ st: Stage, _ f: StageFrame) {
    p.save()
    p.translate(f.cx, f.y(730))
    p.scale(f.q, f.q)
    let size: CGFloat = max(16, 15 / (f.unit * f.q))
    let s: CGFloat = dripSize
    let seat: CGFloat = seatY * s
    drawName(p, "nắp", seat - 107.5 * s, -123, size)
    drawName(p, "nước", seat - 73 * s, -95, size)
    drawName(p, "cà phê", seat - 36 * s, -97, size)
    drawName(p, "ly", -170, -97, size)
    let y: CGFloat = seat + 32 * s
    let w: CGFloat = p.text("đĩa", -181, y, size, chalk)
    trace(p, pts([w - 176, y - 5, -143, y - 5, -135, seat + 7 * s]))
    p.stroke(chalk, 0.8)

    let full: CGFloat = 76 * s
    let floor: CGFloat = glassFloor * s
    let done: Int = dropsDone(st)
    hair(p, -83 * s, floor, -83 * s, floor - full, 1, 1, chalk)
    for i in 0..<27 {
        let v: CGFloat = floor - full * CGFloat(i) / 26
        let there: Bool = i <= done
        let short: CGFloat = there ? -89 : -87
        hair(p, -83 * s, v, (i % 13 == 0 ? -95 : short) * s, v, there ? 1.8 : 0.8, 1, chalk)
    }
    p.restore()
}

func dropsDone(_ st: Stage) -> Int { return Int((st.session.dripped * 26).rounded()) }

func drawName(_ p: Pen, _ word: String, _ y: CGFloat, _ to: CGFloat, _ size: CGFloat) {
    let w: CGFloat = p.text(word, -181, y, size, chalk)
    hair(p, w - 176, y - 5, to, y - 5, 0.8, 1, chalk)
    p.ell(to, y - 5, 2.4, 2.4)
    p.fill(chalk)
}

// MARK: The glass

/// Where the glass stands on the page and how large it is, for the jars, the stirring and the end.
func glassPlace(_ st: Stage, _ f: StageFrame, _ scene: Act) -> [CGFloat] {
    let own: CGFloat = st.session.drink == nil ? 70 : 0
    let add: CGFloat = f.tray - (52 + own) * f.q
    let stir: CGFloat = f.y(692)
    let served: CGFloat = f.y(790)
    if scene == .stir { return [stir, 1.6] }
    if scene == .served { return [served, 1.6] }
    if st.calm { return [add, 1.5] }
    let y: CGFloat = lerp(lerp(add, stir, st.toStir), served, st.toServed)
    return [y, lerp(1.5, 1.6, max(st.toStir, st.toServed))]
}

/// Two blocks at most behind the glass. They rise and sink as the step changes.
func drawGlassGround(_ p: Pen, _ st: Stage, _ f: StageFrame, _ scene: Act) {
    var stir: CGFloat = scene == .stir ? 1 : 0
    var served: CGFloat = scene == .served ? 1 : 0
    if !st.calm {
        stir = st.toStir
        served = st.toServed
    }
    block(p, 0, 0, f.vw, f.vh, paper)
    grid(p, f, f.vw, f.vh)
    let right: CGFloat = f.vw - f.cx
    let add: CGFloat = (1 - stir) * (1 - served)
    if add > 0.01 { block(p, f.cx, lerp(f.vh, f.y(330), add), right, f.vh, milk) }
    if stir > 0.01 { block(p, 0, lerp(f.vh, f.y(420), stir), f.cx, f.vh, milk) }
    if served > 0.01 {
        let y: CGFloat = lerp(f.vh, f.y(404), served)
        block(p, 0, y, f.cx, f.vh, leaf)
        block(p, f.cx, y, right, f.vh, milk)
    }
}

func drawGlassScene(_ p: Pen, _ st: Stage, _ f: StageFrame, _ scene: Act) {
    let place: [CGFloat] = glassPlace(st, f, scene)
    let s: CGFloat = place[1]
    f.place(p, place[0], s)
    p.stamp("shade")
    p.stamp("glass")
    drawContents(p, st, s)
    drawPouredItem(p, st, s)
    if st.spoonIn > 0.02 { drawSpoon(p, st, s) }
    drawSteam(p, st, s, dark)
    if st.phinLift < 1 && scene == .add {
        // The phin is lifted off and carried away.
        let e: CGFloat = smooth(0, 1, st.phinLift)
        let rise: CGFloat = sine(min(1, st.phinLift * 1.25) * pi / 2) * 120
        p.translate(e * 330, -205 - rise - e * 60)
        p.rotate(e * 0.16)
        p.ell(0, 0, 94, 39.5)
        p.clear()
        p.rect(-77, -106, 154, 110)
        p.clear()
        p.ell(0, -104, 77, 33.5)
        p.clear()
        p.stamp("phin-lid")
    }
}

/// The visible side of a round, slightly tapered shape between two heights.
func band(_ p: Pen, _ top: CGFloat, _ bottom: CGFloat) {
    let a: CGFloat = innerR(top)
    let b: CGFloat = innerR(bottom)
    p.begin()
    p.move(-a, top)
    p.line(-b, bottom)
    p.arc(0, bottom, b, glassRy(bottom) - 2, pi, 0, true)
    p.line(a, top)
    p.arc(0, top, a, glassRy(top) - 2, 0, pi, false)
    p.close()
}

/// How dark the lines of a layer are. Milk and cream are left to the paper.
func layerTone(_ rank: Int) -> CGFloat {
    if rank == 10 { return 0.86 }
    return rank == 1 ? 0.34 : -0.3
}

func layerDots(_ rank: Int) -> String {
    if rank == 1 { return "cross" }
    if rank == 22 { return "egg" }
    return rank == 20 ? "cream" : "milk"
}

/// The tone that everything turns into when it is stirred: the more milk, the lighter.
func mixedTone(_ st: Stage) -> CGFloat {
    var pale: CGFloat = 0
    var strong: CGFloat = 1
    for layer in st.layers {
        if layer.rank == 10 {
            strong += layer.full * layer.amount
        } else {
            pale += layer.full * layer.amount
        }
    }
    return 0.87 / (1 + 1.6 * pale / strong)
}

/// Liquids, ice, sugar and ice cream inside the glass.
func drawContents(_ p: Pen, _ st: Stage, _ s: CGFloat) {
    let top: CGFloat = st.liquidTop()
    let covered: Bool = st.creamCover() > 0.4
    if glassFloor - top > 0.4 { drawLiquid(p, st, top, s) }
    if st.sugar > 0.02 { drawSugarBed(p, st.sugar, s) }
    for cube in st.ice {
        if cube.delay > 0 { continue }
        // Ice under cream is out of sight.
        if cube.landed && covered { continue }
        p.save()
        p.translate(cube.x, cube.y)
        p.scale(1, 0.86)
        p.rotate(cube.angle)
        p.scale(cube.size * 0.92 / 30, cube.size * 0.92 / 30)
        p.rect(-15, -15, 30, 30)
        p.clear()
        p.stamp("cube")
        p.restore()
    }
    if st.iceCream > 0 {
        p.ell(0, st.iceCreamY, 40, 36)
        p.clear()
        p.save()
        p.translate(0, st.iceCreamY)
        p.stamp("ice-cream")
        p.restore()
    }
}

func drawLiquid(_ p: Pen, _ st: Stage, _ top: CGFloat, _ s: CGFloat) {
    let squeeze: CGFloat = st.squeeze()
    let mixed: CGFloat = mixedTone(st)
    // Heights and tones of the layers from the bottom up.
    var tops: [CGFloat] = []
    var tones: [CGFloat] = []
    var ranks: [Int] = []
    var y: CGFloat = glassFloor
    for layer in st.layers {
        var h: CGFloat = layer.full * layer.amount * squeeze
        // Ice floats in the coffee, so it makes that layer taller.
        if layer.rank == 10 { h += 24 * st.iceShare * squeeze }
        if h > 0.4 {
            let floor: CGFloat = y
            y -= h
            if st.mix < 0.5 && layer.rank != 10 {
                p.save()
                p.alpha(1 - st.mix * 2)
                band(p, y, floor)
                p.clip()
                p.translate(0, floor)
                p.stamp(layerDots(layer.rank))
                p.restore()
            }
            tops.append(y)
            tones.append(lerp(layerTone(layer.rank), mixed, st.mix))
            ranks.append(layer.rank)
        }
    }
    if tops.isEmpty { return }

    // One line every few units, always at the same heights, so that they stand still as the glass fills.
    let gap: CGFloat = (1.8 + s) / s
    var shape: [CGFloat] = []
    var turns: [CGFloat] = []
    var dips: [CGFloat] = []
    for i in 0..<41 {
        let a: CGFloat = CGFloat(i) / 40 * pi
        turns.append(-cosine(a))
        dips.append(sine(a))
        shape.append(liquid(-cosine(a)))
    }
    p.begin()
    var level: Int = 0
    var v: CGFloat = glassFloor - gap * 0.5
    while v > top {
        while level < tops.count - 1 && v < tops[level] {
            level += 1
        }
        swellLine(p, v, tones[level], gap, shape, turns, dips, st)
        v -= gap
    }
    p.fill(dark)
    for i in 0..<(tops.count - 1) {
        if st.mix < 0.6 {
            trace(p, front(tops[i], innerR(tops[i]), glassRy(tops[i]) - 2))
            p.stroke(dark, 0.7 / s)
        }
    }
    drawSurface(p, st, top, tones[tones.count - 1], ranks[ranks.count - 1], s)
}

/// Adds one level line round the front of the glass that swells with the light.
func swellLine(_ p: Pen, _ y: CGFloat, _ tone: CGFloat, _ gap: CGFloat, _ shape: [CGFloat], _ turns: [CGFloat], _ dips: [CGFloat], _ st: Stage) {
    let rx: CGFloat = innerR(y)
    let ry: CGFloat = glassRy(y) - 2
    var upper: [Pt] = []
    var lower: [Pt] = []
    for i in 0..<shape.count {
        let w: CGFloat = clamp(tone + shape[i], 0, 1) * gap * 0.46
        let x: CGFloat = turns[i] * rx
        let wave: CGFloat = sine(x * 0.09 + st.stirAngle + y * 0.05) * st.stirSpeed * 0.16
        let v: CGFloat = y + dips[i] * ry + wave
        if w > 0.05 {
            upper.append(Pt(x: x, y: v - w))
            lower.append(Pt(x: x, y: v + w))
        } else if !upper.isEmpty {
            addShape(p, upper, lower)
            upper = []
            lower = []
        }
    }
    addShape(p, upper, lower)
}

func addShape(_ p: Pen, _ upper: [Pt], _ lower: [Pt]) {
    let n: Int = upper.count
    if n < 2 { return }
    p.move(upper[0].x, upper[0].y)
    for i in 1..<n { p.line(upper[i].x, upper[i].y) }
    for i in 0..<n { p.line(lower[n - 1 - i].x, lower[n - 1 - i].y) }
    p.close()
}

func drawSurface(_ p: Pen, _ st: Stage, _ y: CGFloat, _ tone: CGFloat, _ rank: Int, _ s: CGFloat) {
    let rx: CGFloat = innerR(y)
    let ry: CGFloat = glassRy(y) - 2 + sine(st.clock * 11) * st.wobble * 0.7
    let gap: CGFloat = (2.2 + s) / s
    let stirring: CGFloat = clamp(st.stirSpeed / 2, 0, 1)
    // Level lines on the surface, lighter where it catches the light.
    p.save()
    p.alpha(1 - stirring)
    p.begin()
    var v: CGFloat = (-ry / gap).rounded(.up) * gap
    while v < ry {
        let half: CGFloat = rx * root(max(0, 1 - v * v / ry / ry))
        var upper: [Pt] = []
        var lower: [Pt] = []
        for i in 0..<25 {
            let x: CGFloat = lerp(-half, half, CGFloat(i) / 24)
            let light: CGFloat = 0.3 * clamp(1 - distance((x + 26) / 30, (v + 6) / 9), 0, 1)
            let w: CGFloat = clamp(tone * 0.62 - light, 0, 1) * gap * 0.46
            if w > 0.05 {
                upper.append(Pt(x: x, y: y + v - w))
                lower.append(Pt(x: x, y: y + v + w))
            }
        }
        addShape(p, upper, lower)
        v += gap
    }
    p.fill(dark)
    p.restore()
    p.ell(0, y, rx, ry)
    p.stroke(dark, 1 / s)
    if rank > 10 && st.mix < 0.5 {
        // Cream stands a little over the edge.
        let dome: CGFloat = (rank == 20 ? 14 : (rank == 22 ? 12 : 9)) * st.creamCover()
        p.begin()
        p.arc(0, y, rx - 3, dome, pi, tau, false)
        p.stroke(dark, 1.2 / s)
    }
    if stirring > 0.05 {
        for i in 0..<5 {
            let a: CGFloat = CGFloat(i) * 1.3 + st.stirAngle
            let r: CGFloat = 13 + CGFloat(i) * 11
            let arc: [Pt] = arcPts(4, y, min(rx - 6, r), min(ry - 2, r * 0.35), a, a + 4.6)
            var upper: [Pt] = []
            var lower: [Pt] = []
            for j in 0..<arc.count {
                let w: CGFloat = 1.2 * sine(CGFloat(j) / CGFloat(arc.count - 1) * pi) * stirring / s
                upper.append(Pt(x: arc[j].x, y: arc[j].y - w))
                lower.append(Pt(x: arc[j].x, y: arc[j].y + w))
            }
            p.begin()
            addShape(p, upper, lower)
            p.fill(dark)
        }
    }
    p.save()
    p.ell(0, y, rx, ry)
    p.clip()
    for ripple in st.rings {
        for i in 0..<3 {
            let t: CGFloat = ripple.age - CGFloat(i) * 0.13
            if t > 0 && t < 1.2 {
                let r: CGFloat = 4 + t * 62
                p.ell(ripple.x, y, r, r * flat)
                p.stroke(dark, 1.5 * (1 - t / 1.25) / s)
            }
        }
    }
    p.restore()
}

/// Sugar on the floor of the glass: grains of paper in the dark coffee.
func drawSugarBed(_ p: Pen, _ left: CGFloat, _ s: CGFloat) {
    let dice: Dice = Dice(8)
    p.begin()
    for i in 0..<90 {
        let a: CGFloat = dice.next() * pi
        let q: CGFloat = root(dice.next())
        let size: CGFloat = 0.9 + dice.next() * 1.1
        if CGFloat(i) / 90 < left { p.oval(cosine(a) * q * 50, glassFloor + sine(a) * q * 17 - 2, size, size) }
    }
    p.clear()
    p.stroke(dark, 0.5 / s)
}

/// Whatever is being poured in from above.
func drawPouredItem(_ p: Pen, _ st: Stage, _ s: CGFloat) {
    guard let item = st.pouringItem else { return }
    if item == .ice || item == .iceCream || st.pourFlow < 0.02 { return }
    let top: CGFloat = st.liquidTop()
    let mouth: CGFloat = -glassH - 150
    let t: CGFloat = st.pourTime
    if item == .sugar {
        p.begin()
        for i in 0..<70 {
            let v: CGFloat = CGFloat(i) / 70
            let y: CGFloat = mouth + (top - mouth) * v
            p.oval(sine(CGFloat(i) * 7.3 + t * 40) * lerp(2, 6, v), y, 0.7, 0.7)
        }
        p.fill(dark)
        return
    }
    let w: CGFloat = 5.5 * st.pourFlow
    let end: CGFloat = min(top, lerp(mouth, top + 10, clamp((t - 0.3) * 6, 0, 1)))
    let left: [Pt] = [Pt(x: -w, y: mouth), Pt(x: w * -0.68, y: lerp(mouth, end, 0.4)), Pt(x: w * -0.56, y: end)]
    trace(p, joined([left, backwards(mirror(left))]))
    p.close()
    p.clear()
    trace(p, left)
    p.stroke(dark, 1.2 / s)
    trace(p, mirror(left))
    p.stroke(dark, 1.2 / s)
    if end > mouth + 30 { hair(p, w * 0.3, mouth + 8, w * 0.2, end - 8, 0.8, s, dark) }
}

/// The long spoon for stirring. The origin is its foot.
func drawSpoon(_ p: Pen, _ st: Stage, _ s: CGFloat) {
    p.save()
    let deep: CGFloat = lerp(-glassH - 180, -46, smooth(0, 1, st.spoonIn))
    p.translate(cosine(st.stirAngle) * 26, deep + sine(st.stirAngle) * 7)
    p.rotate(0.13)
    p.rect(-3, -262, 6, 262)
    p.clear()
    hair(p, -2.4, 0, -1.6, -260, 1.3, s, dark)
    hair(p, 2.6, 0, 1.8, -260, 1.7, s, dark)
    p.begin()
    p.arc(0, -260, 1.8, 3, pi, tau, false)
    p.stroke(dark, 1.3 / s)
    p.restore()
}

/// Steam: a few fine lines that swell, sway and thin out.
func drawSteam(_ p: Pen, _ st: Stage, _ s: CGFloat, _ shade: Shade) {
    for puff in st.steam {
        let u: CGFloat = puff.age / puff.life
        let most: CGFloat = smooth(0, 0.3, u) * smooth(1, 0.4, u) * puff.strength
        if puff.strength < 0.7 || most < 0.1 { continue }
        var upper: [Pt] = []
        var lower: [Pt] = []
        for i in 0..<15 {
            let v: CGFloat = CGFloat(i) / 14
            let x: CGFloat = puff.x + sine(v * 5 + puff.seed + puff.age) * 3
            let w: CGFloat = sine(v * pi) * most * 0.8 / s
            let y: CGFloat = puff.y - v * puff.r * 2.4
            upper.append(Pt(x: x - w, y: y))
            lower.append(Pt(x: x + w, y: y))
        }
        p.begin()
        addShape(p, upper, lower)
        p.fill(shade)
    }
}

// MARK: The menu

/// A finished glass for the menu. The origin is the bottom centre of the glass.
func drawFinishedDrink(_ p: Pen, _ drink: Drink, _ s: CGFloat) {
    let st: Stage = Stage(session: BrewSession(drink: drink))
    st.brim = 128
    st.finish(drink)
    p.stamp("glass")
    drawContents(p, st, s)
}
