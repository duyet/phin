import SwiftUI
import PhinCore

/// Sizes for one screen. Art is laid out in design units on a view 390 wide or 640 high.
final class StageFrame {
    let unit: CGFloat
    let vw: CGFloat
    let vh: CGFloat
    let cx: CGFloat
    /// Size of the props on the table.
    let k: CGFloat
    /// Where the glass stands.
    let base: CGFloat
    /// Back edge of the table.
    let edge: CGFloat

    init(width: CGFloat, height: CGFloat, safeBottom: CGFloat) {
        self.unit = max(0.1, min(width / 390, height / 640))
        self.vw = width / self.unit
        self.vh = height / self.unit
        self.cx = self.vw / 2
        self.k = clamp(self.vh / 844, 0.76, 1.08)
        self.base = self.vh * 0.785 - safeBottom / self.unit * 0.35
        self.edge = self.base - 128 * self.k
    }

    /// From points on the screen to stage units.
    func stageX(_ x: CGFloat, _ st: Stage) -> CGFloat {
        return (x / self.unit - self.cx) / st.zoom / self.k
    }

    func stageY(_ y: CGFloat, _ st: Stage) -> CGFloat {
        let fy: CGFloat = self.base + st.focusY * self.k
        return ((y / self.unit - fy) / st.zoom + fy - self.base) / self.k
    }
}

/// The whole picture for one moment.
func drawStage(_ p: Pen, _ st: Stage, _ f: StageFrame, _ guides: Bool) {
    let fy: CGFloat = f.base + st.focusY * f.k
    p.save()
    p.scale(f.unit, f.unit)

    // The street moves less than the table, for depth.
    let far: CGFloat = 1 + (st.zoom - 1) * 0.55
    p.save()
    p.translate(f.cx, fy)
    p.scale(far, far)
    p.translate(-f.cx, -fy)
    p.image("street", 0, 0, f.vw, f.vh)
    p.restore()

    p.save()
    p.translate(f.cx, fy)
    p.scale(st.zoom, st.zoom)
    p.translate(-f.cx, -fy)
    p.image("table", 0, 0, f.vw, f.vh)

    p.translate(f.cx, f.base)
    p.scale(f.k, f.k)
    drawGlassBack(p)
    drawContents(p, st)
    if st.spoonIn > 0.02 { drawStirring(p, st) }
    drawGlassFront(p, st.phinLift > 0)

    if st.phinLift < 1 {
        let e: CGFloat = smooth(0, 1, st.phinLift)
        p.save()
        let rise: CGFloat = sine(min(1, st.phinLift * 1.25) * pi / 2) * 120
        p.translate(e * 330, -rise - e * 60)
        p.rotate(e * 0.16)
        p.image("phin", -104, -glassH - 138, 208, 184)
        if !st.lidOn { drawInside(p, st) }
        if st.session.spill > 0 { drawSpill(p, CGFloat(st.session.spill)) }
        if st.lidOn { drawMovingLid(p, st) }
        p.restore()
    }
    if !st.lidOn { drawMovingLid(p, st) }
    drawGrains(p, st)
    if st.scoopX < 300 {
        p.save()
        p.translate(st.scoopX, st.scoopY)
        p.rotate(st.scoopTilt)
        drawScoop(p, clamp(1 - CGFloat(st.session.grounds) * 0.7, 0, 1))
        p.restore()
    }
    drawStream(p, st)
    drawSteam(p, st)
    if st.kettleX < 275 {
        p.save()
        p.translate(st.kettleX, st.kettleY)
        p.rotate(st.tilt)
        p.scale(0.92, 0.92)
        p.image("kettle", -14, -92, 204, 168)
        p.restore()
    }
    if guides { drawGuides(p, st) }
    p.restore()

    p.image("light", 0, 0, f.vw, f.vh)
    p.restore()
}

func drawStirring(_ p: Pen, _ st: Stage) {
    p.save()
    band(p, -glassH - 200, glassFloor - 4, 5)
    p.clip()
    p.translate(cosine(st.stirAngle) * 26, lerp(-glassH - 180, -46, smooth(0, 1, st.spoonIn)) + sine(st.stirAngle) * 7)
    drawLongSpoon(p)
    p.restore()
    // The part that is under the surface is tinted by the drink.
    let top: CGFloat = st.liquidTop()
    p.save()
    band(p, top, glassFloor, 4.5)
    p.clip()
    p.fillRect(-90, top - 30, 180, 240, rgba(112, 62, 28, 0.55 * st.spoonIn))
    p.restore()
}

/// What you see when you look into the open phin.
func drawInside(_ p: Pen, _ st: Stage) {
    let bed: CGFloat = st.bedDepth()
    let water: CGFloat = CGFloat(st.session.water)
    p.save()
    p.translate(0, openY)
    p.ell(0, 0, openRX, openRY)
    p.clip()
    p.fillRect(-72, -32, 144, 64, linear(-71, 0, 71, 0, [s(0, hex(0x5d5953)), s(0.2, hex(0x8f8a80)), s(0.42, hex(0xc6c0b1)), s(0.6, hex(0xf3eedf)), s(0.75, hex(0xb7b1a3)), s(1, hex(0x6a655e))]))
    p.fillRect(-72, -32, 144, 64, linear(0, -31, 0, 14, [s(0, rgba(50, 38, 32, 0.05)), s(1, rgba(50, 30, 20, 0.62))]))

    // Fill line: a copper ring pressed into the wall. It glows when it is reached.
    let glow: CGFloat = st.praised ? exp(-(st.clock - st.praisedAt) * 1.4) : 0
    p.ellArc(0, lineD + 0.9, 70, 30.4, pi, tau)
    p.stroke(rgba(70, 30, 16, 0.55), 3.6)
    p.ellArc(0, lineD, 70, 30.4, pi, tau)
    p.stroke(hex(0xd9672d), 2.4)
    if glow > 0.02 {
        p.ellArc(0, lineD, 70, 30.4, pi, tau)
        p.stroke(rgba(255, 236, 170, glow), 7 * glow + 1.5)
    }

    // Coffee bed. It darkens as it takes up water.
    if st.session.grounds > 0.01 {
        p.ell(0, bed, 70, 30.5)
        p.fill(hex(0x371c10))
        p.fillRect(-72, bed, 144, 60, hex(0x371c10))
        p.image("grounds", -72, bed - 32, 144, 64)
        p.ell(0, bed, 70, 30.5)
        p.fill(rgba(34, 13, 5, 0.62 * st.wet))
    } else {
        // Empty: the holes in the bottom of the phin.
        for i in 0..<5 {
            p.ell(-32 + CGFloat(i) * 16, 24, 2.4, 1.2)
            p.fill(rgba(30, 24, 20, 0.8))
        }
    }

    if water > 0.004 { drawWater(p, st, water) }
    p.ellArc(0, 0, openRX + 1, openRY + 1, pi * 0.95, pi * 1.75)
    p.stroke(rgba(30, 16, 10, 0.4), 5)
    p.restore()
}

func drawWater(_ p: Pen, _ st: Stage, _ water: CGFloat) {
    let cy: CGFloat = st.waterDepth() + sine(st.clock * 13) * st.agitate * 0.55
    p.save()
    p.ell(0, cy, 70, 30.4)
    p.clip()
    p.save()
    p.alpha(smooth(0, 0.22, water))
    p.fillRect(-72, cy - 34, 144, 70, radial(-5, cy - 3, 4, 74, [s(0, hex(0x7d4520)), s(0.45, hex(0x5b2d13)), s(0.82, hex(0x3d1a0a)), s(1, hex(0x6f3d1a))]))
    p.restore()
    let dice = Dice(90)
    for _ in 0..<50 {
        let a: CGFloat = dice.next() * tau + st.clock * 0.05 + st.swirl * 0.5
        let q: CGFloat = root(dice.next()) * 0.97
        let r: CGFloat = 0.5 + dice.next() * 1.1
        p.ell(cosine(a) * q * 68, cy + sine(a) * q * 28, r, r * 0.7)
        p.fill(dice.next() > 0.5 ? rgba(28, 10, 4, 0.8) : rgba(120, 70, 36, 0.8))
    }
    for ring in st.phinRings {
        let rad: CGFloat = 5 + ring.age * 74
        p.ell(ring.x * 68, cy + ring.z * 20, rad, rad * 0.43)
        p.stroke(rgba(255, 220, 170, power(1 - ring.age / 0.9, 1.5) * 0.5), 1.2)
    }
    // Bloom: tan froth, bubble by bubble.
    for f in st.foam {
        if f.r > 0.2 {
            let x: CGFloat = f.x * 68
            let y: CGFloat = cy + f.z * 28
            p.ell(x + 0.7, y + 1.1, f.r * 1.05, f.r * 0.62)
            p.fill(rgba(58, 26, 10, 0.45))
            p.ell(x, y, f.r, f.r * 0.58)
            p.fill(f.tone < 0.4 ? hex(0xc99660) : (f.tone < 0.75 ? hex(0xb07a45) : hex(0xdcb47c)))
            p.ell(x - f.r * 0.12, y - f.r * 0.1, f.r * 0.7, f.r * 0.38)
            p.fill(rgba(255, 232, 190, 0.45))
            if f.r > 3 {
                p.ell(x - f.r * 0.34, y - f.r * 0.24, f.r * 0.2, f.r * 0.12)
                p.fill(rgba(255, 252, 238, 0.8))
            }
        }
    }
    if st.flow > 0.1 && st.landedAgo < 0.1 {
        p.save()
        p.translate(st.landX * 71, cy + st.landZ * 20)
        p.scale(1, 0.45)
        let r: CGFloat = 15 + sine(st.clock * 23) * 2
        p.ell(0, 0, r, r)
        p.fill(radial(0, 0, 0, r, [s(0, rgba(255, 246, 222, 0.95)), s(0.5, rgba(240, 206, 154, 0.6)), s(1, rgba(230, 180, 120, 0))]))
        p.restore()
    }
    p.save()
    p.translate(-30, cy - 14)
    p.rotate(-0.2)
    p.ell(0, 0, 22, 4.4)
    p.fill(rgba(255, 248, 226, 0.3 * smooth(0.2, 0.7, water)))
    p.restore()
    p.restore()
    p.ellArc(0, cy, 69.5, 30, pi, tau)
    p.stroke(rgba(255, 222, 170, 0.6), 1.2)
}

/// Threads of water down the outside when it runs over.
func drawSpill(_ p: Pen, _ spill: CGFloat) {
    let threads: [[CGFloat]] = [[-0.62, 0, 3.4, 7], [-0.18, 0.12, 4.4, -6], [0.3, 0.05, 3.2, 8], [0.68, 0.22, 2.8, -5]]
    for thread in threads {
        let run: CGFloat = smooth(thread[1] * 0.5, thread[1] * 0.5 + 0.3, spill)
        if run > 0 {
            let x0: CGFloat = thread[0] * 75
            let x1: CGFloat = lerp(x0, thread[0] * 70, run)
            let dip: CGFloat = root(1 - thread[0] * thread[0])
            let y0: CGFloat = openY + dip * 33.5
            let y1: CGFloat = lerp(y0, -glassH - 2 + dip * 26, run)
            let w: CGFloat = thread[2]
            p.begin()
            p.move(x0, y0 - 3)
            p.cubic(x0 + thread[3], lerp(y0, y1, 0.35), x1 - thread[3], lerp(y0, y1, 0.7), x1, y1)
            p.strokeRound(rgba(82, 42, 20, 0.55), w + 1.6)
            p.strokeRound(rgba(196, 132, 78, 0.7), w)
            p.ell(x1, y1, w * 0.8, w)
            p.fill(rgba(150, 92, 48, 0.85))
        }
    }
}

func drawMovingLid(_ p: Pen, _ st: Stage) {
    let resting: Bool = !st.lidOn && st.lidTime == 0
    if resting {
        softSpot(p, st.lidX + 14, st.lidY + 12, 104, 44, 0, 0.5)
    }
    p.save()
    p.translate(st.lidX, st.lidY - abs(sine(st.lidBounce * 7)) * st.lidBounce * 3)
    p.rotate(st.lidTurn)
    if resting { p.scale(0.92, 0.92) }
    p.image("lid", -84, -40, 168, 82)
    // A slow glint invites the tap once there is enough water.
    if resting && st.session.canPlaceLid && !st.pressing {
        let t: CGFloat = st.clock.truncatingRemainder(dividingBy: 2) / 1.1
        if t < 1 {
            let x: CGFloat = lerp(-110, 110, t)
            p.ell(0, -5, 76, 32.5)
            p.clip()
            p.fillRect(-80, -40, 160, 70, linear(x - 26, 0, x + 26, 10, [s(0, rgba(255, 255, 240, 0)), s(0.5, rgba(255, 255, 240, 0.85)), s(1, rgba(255, 255, 240, 0))]))
        }
    }
    p.restore()
}

func drawGrains(_ p: Pen, _ st: Stage) {
    for grain in st.grains {
        // Grains disappear behind the near rim of the phin.
        if grain.y < openY + openRY - 6 {
            p.ell(grain.x, grain.y, grain.r, grain.r * 1.3)
            p.fill(hex(0x4a2712))
        }
    }
}

func waterWidth(_ bit: WaterBit, _ st: Stage) -> CGFloat {
    let thin: CGFloat = lerp(1, 0.68, clamp((bit.y - st.kettleY) / 110, 0, 1))
    return bit.w * thin + sine(bit.y * 0.16 - st.clock * 30) * 0.35
}

/// Water from the kettle, drawn as unbroken runs.
func drawStream(_ p: Pen, _ st: Stage) {
    var run: [WaterBit] = []
    for bit in st.stream {
        if bit.starts && run.count > 1 { drawRun(p, st, run) }
        if bit.starts { run = [] }
        run.append(bit)
    }
    if st.flow > 0.03 {
        run.append(WaterBit(x: st.kettleX + 1, y: st.kettleY - 2, vx: 0, vy: 0, w: 4 * st.flow + 1, z: 0, starts: false))
    }
    if run.count > 1 { drawRun(p, st, run) }
    for drop in st.splashes {
        p.ell(drop.x, drop.y, drop.r, drop.r)
        p.fill(rgba(255, 240, 212, (1 - drop.age / 0.32) * 0.95))
    }
}

func drawRun(_ p: Pen, _ st: Stage, _ run: [WaterBit]) {
    var bits: [WaterBit] = []
    // Carry the foot of the stream right down to the surface.
    if st.landedAgo < 0.06 {
        bits.append(WaterBit(x: run[0].x - 1, y: openY + st.waterDepth() + run[0].z * 20, vx: 0, vy: 0, w: run[0].w * 1.25, z: 0, starts: false))
    }
    for bit in run { bits.append(bit) }
    let n: Int = bits.count
    p.begin()
    for i in 0..<n {
        let x: CGFloat = bits[i].x - waterWidth(bits[i], st)
        if i == 0 {
            p.move(x, bits[i].y)
        } else {
            p.line(x, bits[i].y)
        }
    }
    for i in 0..<n {
        let bit: WaterBit = bits[n - 1 - i]
        p.line(bit.x + waterWidth(bit, st), bit.y)
    }
    p.close()
    p.fill(rgba(214, 236, 238, 0.62))
    p.strokeRound(rgba(92, 122, 128, 0.55), 0.9)
    p.begin()
    for i in 0..<n {
        let x: CGFloat = bits[i].x - waterWidth(bits[i], st) * 0.38
        if i == 0 {
            p.move(x, bits[i].y)
        } else {
            p.line(x, bits[i].y)
        }
    }
    p.strokeRound(rgba(255, 255, 255, 0.95), 1.5)
}

func drawSteam(_ p: Pen, _ st: Stage) {
    for puff in st.steam {
        let u: CGFloat = puff.age / puff.life
        let r: CGFloat = puff.r * (1 + u * 2.1)
        let a: CGFloat = smooth(0, 0.22, u) * smooth(1, 0.35, u) * puff.strength
        p.save()
        p.translate(puff.x, puff.y)
        p.scale(0.8, 1.25)
        p.ell(0, 0, r, r)
        p.fill(radial(0, 0, 0, r, [s(0, rgba(255, 250, 240, 0.5 * a)), s(0.35, rgba(255, 248, 236, 0.28 * a)), s(0.7, rgba(255, 246, 232, 0.08 * a)), s(1, rgba(255, 246, 232, 0))]))
        p.restore()
    }
}

/// Small gauge next to the phin with a mark to aim for.
func drawGuides(_ p: Pen, _ st: Stage) {
    let now: BrewStep = st.session.step
    var value: CGFloat = 0
    var goal: CGFloat = 0
    var color: Shade = hex(0x7a4423)
    if now == .scoop {
        value = CGFloat(st.session.grounds)
        goal = CGFloat(st.session.groundsGoal)
    } else if now == .bloom || now == .fill {
        value = CGFloat(st.session.water) / 1.3
        goal = now == .bloom ? CGFloat(BrewSession.bloomGoal) / 1.3 : 1 / 1.3
        color = hex(0x5fa9b8)
    } else {
        return
    }
    let x: CGFloat = -132
    let top: CGFloat = openY - 24
    let h: CGFloat = 116
    p.roundRect(x - 9, top - 9, 18, h + 18, 9)
    p.fill(rgba(46, 26, 18, 0.62))
    p.roundRect(x - 5, top - 5, 10, h + 10, 5)
    p.fill(rgba(255, 244, 220, 0.28))
    p.roundRect(x - 5, top + h * (1 - value) - 5, 10, h * value + 10, 5)
    p.fill(color)
    // The good range, then the exact mark.
    p.roundRect(x - 12, top + h * (1 - goal) - 8, 24, 16, 6)
    p.stroke(rgba(255, 214, 120, 0.95), 2.2)
    if now == .bloom && st.session.water >= BrewSession.bloomMinimum && st.flow < 0.03 {
        // Ring that closes while the coffee blooms.
        let share: CGFloat = clamp(CGFloat(st.session.rest / BrewSession.bloomSeconds), 0, 1)
        p.ell(x, top + h + 30, 11, 11)
        p.stroke(rgba(46, 26, 18, 0.62), 6)
        p.ellArc(x, top + h + 30, 11, 11, -pi / 2, -pi / 2 + tau * share)
        p.strokeRound(hex(0xffd678), 4)
    }
}

/// A finished glass, for the menu. The origin is the bottom centre of the glass.
func drawFinishedDrink(_ p: Pen, _ drink: Drink) {
    let st = Stage(session: BrewSession(drink: drink))
    st.finish(drink)
    drawGlassBack(p)
    drawContents(p, st)
    drawGlassFront(p, true)
}
