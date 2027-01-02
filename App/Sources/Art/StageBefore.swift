#if DEBUG
import Foundation
import PhinCore

// How the picture was drawn before the ground and the ink were two sheets. Only the
// comparison that CI runs (-compareDrawing) uses it. Delete it once the numbers are in.

func drawStageBefore(_ p: Pen, _ st: Stage, _ f: StageFrame, _ guides: Bool) {
    p.save()
    p.scale(f.unit, f.unit)
    let t: CGFloat = clamp(st.sceneTime / 0.45, 0, 1)
    if t >= 1 {
        drawSceneBefore(p, st, f, guides, st.scene)
        p.restore()
        return
    }
    drawSceneBefore(p, st, f, guides, st.oldScene)
    p.save()
    if st.calm {
        p.alpha(t)
    } else {
        // The new drawing comes in behind a hard edge, like a sheet pulled across.
        let e: CGFloat = smooth(0, 1, t)
        if st.scene == .pour {
            p.rect(0, f.vh * (1 - e), f.vw, f.vh)
        } else if st.scene == .drip {
            p.rect(0, 0, f.vw * e, f.vh)
        } else {
            p.rect(f.vw * (1 - e), 0, f.vw, f.vh)
        }
        p.clip()
    }
    drawSceneBefore(p, st, f, guides, st.scene)
    p.restore()
    p.restore()
}

func drawSceneBefore(_ p: Pen, _ st: Stage, _ f: StageFrame, _ guides: Bool, _ scene: Act) {
    switch scene {
    case .scoop:
        block(p, 0, 0, f.vw, f.vh, paper)
        grid(p, f, f.cx, f.vh)
        block(p, f.cx, 0, f.vw - f.cx, f.y(560), milk)
        p.layer({ (sheet: Pen) -> Void in drawScooping(sheet, st, f) })
        if guides { drawMeasureBefore(p, st, f) }
    case .pour:
        block(p, 0, 0, f.vw, f.vh, paper)
        grid(p, f, f.vw, f.y(474))
        block(p, 0, f.y(474), f.vw, f.vh, leaf)
        // Each sheet is no larger than its drawing, which keeps a frame cheap.
        p.save()
        p.rect(f.cx - 124 * f.q, f.y(452), 248 * f.q, f.y(612) - f.y(452) + 124 * f.q)
        p.clip()
        p.layer({ (sheet: Pen) -> Void in drawFromAboveBefore(sheet, st, f, guides) })
        p.restore()
        p.save()
        p.rect(f.cx - 195 * f.q, 0, 540 * f.q, f.y(452) + 24 * f.q)
        p.clip()
        p.layer({ (sheet: Pen) -> Void in drawPouring(sheet, st, f) })
        p.restore()
        if guides { drawLevels(p, st, f) }
        if st.session.step != .drip { drawRestingLid(p, st, f) }
    case .drip:
        block(p, 0, 0, f.cx, f.vh, dark)
        block(p, f.cx, 0, f.vw - f.cx, f.vh, milk)
        p.save()
        p.rect(f.cx - 170 * f.q, 0, 170 * f.q, f.vh)
        p.clip()
        p.layer({ (sheet: Pen) -> Void in drawCutHalf(sheet, st, f) })
        p.restore()
        p.save()
        p.rect(f.cx, 0, 170 * f.q, f.vh)
        p.clip()
        p.layer({ (sheet: Pen) -> Void in drawWholeHalf(sheet, st, f) })
        p.restore()
        if guides { drawNamesBefore(p, st, f) }
    default:
        drawGlassGround(p, st, f, scene)
        p.layer({ (sheet: Pen) -> Void in drawGlassScene(sheet, st, f, scene) })
    }
}

func drawMeasureBefore(_ p: Pen, _ st: Stage, _ f: StageFrame) {
    p.save()
    p.translate(f.cx - 167 * f.q, f.y(548) + 12 * f.q)
    p.scale(f.q, f.q)
    let h: CGFloat = 160
    hair(p, 0, 0, 0, -h, 1.2, 1, dark)
    for i in 0..<11 {
        let y: CGFloat = CGFloat(i) * h / -10
        let long: Bool = i % 5 == 0
        hair(p, 0, y, long ? 11 : 6, y, long ? 1.3 : 0.8, 1, dark)
    }
    let value: CGFloat = CGFloat(st.session.grounds) * h
    block(p, -6, -value, 6, value, dark)
    pointer(p, 14, CGFloat(st.session.groundsGoal) * -h, 13)
    p.restore()
}

func drawFromAboveBefore(_ p: Pen, _ st: Stage, _ f: StageFrame, _ guides: Bool) {
    let s: CGFloat = pourSize
    // Lines of projection join the two views.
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

func drawNamesBefore(_ p: Pen, _ st: Stage, _ f: StageFrame) {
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
    let done: Int = Int((st.session.dripped * 26).rounded())
    hair(p, -83 * s, floor, -83 * s, floor - full, 1, 1, chalk)
    for i in 0..<27 {
        let v: CGFloat = floor - full * CGFloat(i) / 26
        let there: Bool = i <= done
        let short: CGFloat = there ? -89 : -87
        hair(p, -83 * s, v, (i % 13 == 0 ? -95 : short) * s, v, there ? 1.8 : 0.8, 1, chalk)
    }
    p.restore()
}
#endif
