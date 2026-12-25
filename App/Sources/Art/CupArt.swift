import SwiftUI
import PhinCore

// The glass and what is in it, plus the jars. Origins are given on each function.

/// The visible side of a round, slightly tapered shape between two heights.
func band(_ p: Pen, _ top: CGFloat, _ bottom: CGFloat, _ inset: CGFloat) {
    let a: CGFloat = glassR(top) - inset
    let b: CGFloat = glassR(bottom) - inset
    p.begin()
    p.move(-a, top)
    p.line(-b, bottom)
    p.arc(0, bottom, b, b * flat, pi, 0, true)
    p.line(a, top)
    p.arc(0, top, a, a * flat, 0, pi, false)
    p.close()
}

func drawGlassBack(_ p: Pen) {
    p.begin()
    p.move(-rimR, -glassH)
    p.line(-baseR, 0)
    p.arc(0, 0, baseR, baseR * flat, pi, 0, true)
    p.line(rimR, -glassH)
    p.arc(0, -glassH, rimR, rimR * flat, 0, pi, true)
    p.close()
    p.fill(linear(-rimR, 0, rimR, 0, [s(0, rgba(236, 250, 244, 0.5)), s(0.12, rgba(226, 244, 236, 0.16)), s(0.5, rgba(240, 250, 240, 0.1)), s(0.88, rgba(200, 226, 216, 0.18)), s(1, rgba(230, 246, 238, 0.46))]))
    p.ellArc(0, -glassH, rimR - 1, (rimR - 1) * flat, pi, tau)
    p.stroke(rgba(255, 255, 250, 0.75), 2)
    band(p, glassFloor, 0, 0)
    p.fill(linear(-baseR, 0, baseR, 0, [s(0, rgba(70, 112, 104, 0.55)), s(0.25, rgba(226, 248, 238, 0.55)), s(0.5, rgba(120, 164, 152, 0.35)), s(0.78, rgba(255, 244, 208, 0.7)), s(1, rgba(60, 98, 92, 0.55))]))
}

func drawGlassFront(_ p: Pen, _ rimShows: Bool) {
    p.save()
    band(p, -glassH, 0, 0)
    p.clip()
    for i in 0..<11 {
        let a: CGFloat = sine((CGFloat(i) - 5) / 5.6 * pi / 2)
        let x0: CGFloat = a * glassR(-104)
        let x1: CGFloat = a * baseR
        let dip: CGFloat = root(1 - a * a) * flat
        p.begin()
        p.move(x0, -104 + dip * 66)
        p.line(x1, dip * baseR - 1)
        p.stroke(i < 6 ? rgba(255, 255, 246, 0.3) : rgba(255, 240, 206, 0.17), 1.2)
    }
    p.fillRect(-rimR, -glassH - 10, rimR * 2, glassH + 50, linear(-rimR, 0, rimR, 0, [s(0, rgba(40, 66, 62, 0.34)), s(0.07, rgba(255, 255, 255, 0.3)), s(0.14, rgba(255, 255, 255, 0)), s(0.88, rgba(255, 255, 255, 0)), s(0.94, rgba(255, 244, 214, 0.36)), s(1, rgba(40, 60, 58, 0.36))]))
    let shine: Shade = linear(0, -glassH, 0, 0, [s(0, rgba(255, 255, 250, 0.2)), s(0.3, rgba(255, 255, 250, 0.55)), s(0.8, rgba(255, 255, 250, 0.26)), s(1, rgba(255, 255, 250, 0.05))])
    p.begin()
    p.move(-60, -glassH)
    p.line(-45, -glassH)
    p.line(-36, 10)
    p.line(-45, 6)
    p.close()
    p.fill(shine)
    p.begin()
    p.move(-41, -glassH)
    p.line(-38, -glassH)
    p.line(-30, 10)
    p.line(-32, 10)
    p.close()
    p.fill(shine)
    p.begin()
    p.move(57, -glassH)
    p.line(62, -glassH)
    p.line(48, 10)
    p.line(44, 10)
    p.close()
    p.fill(rgba(255, 240, 208, 0.3))
    p.restore()
    p.ellArc(0, -1, baseR - 1.5, (baseR - 1.5) * flat, 0.35, 2.7)
    p.stroke(rgba(255, 255, 246, 0.85), 1.6)
    p.ell(30, 10, 9, 2.4)
    p.fill(rgba(255, 240, 190, 0.9))
    p.ell(-33, 8, 6, 2)
    p.fill(rgba(255, 255, 250, 0.8))
    if rimShows {
        p.ellArc(0, -glassH + 0.8, rimR - 1, (rimR - 1) * flat, 0, pi)
        p.stroke(rgba(60, 84, 78, 0.4), 3.4)
        p.ellArc(0, -glassH, rimR - 1, (rimR - 1) * flat, 0, pi)
        p.stroke(rgba(255, 255, 250, 0.95), 2)
    }
}

func drawIceCube(_ p: Pen, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ angle: CGFloat) {
    p.save()
    p.translate(x, y)
    p.rotate(angle)
    p.roundRect(-size / 2, -size / 2, size, size, size * 0.24)
    p.fill(linear(-size / 2, -size / 2, size / 2, size / 2, [s(0, rgba(255, 255, 255, 0.82)), s(0.45, rgba(214, 234, 236, 0.4)), s(1, rgba(240, 250, 250, 0.62))]))
    p.stroke(rgba(255, 255, 255, 0.8), 1.4)
    p.roundRect(-size * 0.27, -size * 0.27, size * 0.54, size * 0.54, size * 0.14)
    p.fill(rgba(255, 255, 255, 0.24))
    p.begin()
    p.move(-size * 0.34, -size * 0.1)
    p.quad(-size * 0.34, -size * 0.34, -size * 0.06, -size * 0.34)
    p.strokeRound(rgba(255, 255, 255, 0.95), 2)
    p.restore()
}

/// Liquids, ice, sugar and ice cream inside the glass.
func drawContents(_ p: Pen, _ st: Stage) {
    let top: CGFloat = st.liquidTop()
    let k: CGFloat = st.squeeze()
    let depth: CGFloat = glassFloor - top
    let sugarLeft: CGFloat = st.sugar
    let covered: Bool = st.creamCover() > 0.4
    if depth > 0.4 {
        // The colour that everything turns into when it is stirred.
        var sum: CGFloat = 0.001
        var mr: CGFloat = 0
        var mg: CGFloat = 0
        var mb: CGFloat = 0
        for layer in st.layers {
            // Dripped coffee is mostly water, so milk wins.
            let weight: CGFloat = layer.full * layer.amount * (layer.rank == 10 ? 0.6 : 1)
            sum += weight
            mr += layer.r * weight
            mg += layer.g * weight
            mb += layer.b * weight
        }
        mr = mr / sum
        mg = mg / sum
        mb = mb / sum
        // Milk and coffee make caramel, not grey.
        let warm: CGFloat = clamp(mr / 140, 0, 1)
        mr = min(255, mr + 16 * warm)
        mb = mb * (1 - 0.16 * warm)

        let ice: CGFloat = 24 * st.iceShare * k
        p.save()
        band(p, top, glassFloor, 4.5)
        p.clip()
        var y: CGFloat = glassFloor
        var tops: [CGFloat] = []
        for layer in st.layers {
            var h: CGFloat = layer.full * layer.amount * k
            // Ice floats in the coffee, so it makes that layer taller.
            if layer.rank == 10 { h += ice }
            if h < 0.05 {
                tops.append(y)
                continue
            }
            band(p, y - h, y + 1, 0)
            p.fill(rgba(lerp(layer.r, mr, st.mix), lerp(layer.g, mg, st.mix), lerp(layer.b, mb, st.mix), 1))
            y -= h
            tops.append(y)
        }
        // Layers run into each other where they meet.
        for i in 0..<st.layers.count {
            if i + 1 >= st.layers.count { break }
            let low: CupLayer = st.layers[i]
            let high: CupLayer = st.layers[i + 1]
            if low.amount < 0.05 || high.amount < 0.05 { continue }
            let reach: CGFloat = min(20, high.full * high.amount * k * 0.55) * (1 + st.stirSpeed * 0.4)
            for j in 0..<7 {
                let u: CGFloat = CGFloat(j) / 6
                let lift: CGFloat = reach * (1 - u)
                drawWave(p, tops[i], lift, st.clock + st.stirAngle * 0.6, u)
                let blend: CGFloat = 0.55 - u * 0.4
                let strength: CGFloat = (0.12 + u * 0.14) * (1 - st.mix)
                p.fill(rgba(lerp(low.r, high.r, blend), lerp(low.g, high.g, blend), lerp(low.b, high.b, blend), strength))
            }
        }
        // Swirls while stirring.
        if st.stirSpeed > 0.3 {
            for j in 0..<5 {
                let a: CGFloat = st.stirAngle * (0.8 + CGFloat(j) * 0.13) + CGFloat(j) * 1.9
                let yy: CGFloat = lerp(top + 14, glassFloor - 6, CGFloat(j) / 4)
                p.ell(cosine(a) * 26, yy, 30, 7)
                p.fill(j % 2 == 0 ? rgba(255, 236, 200, 0.05 * st.stirSpeed) : rgba(60, 24, 8, 0.05 * st.stirSpeed))
            }
        }
        // Round shading.
        p.fillRect(-90, top - 40, 180, depth + 90, linear(-66, 0, 66, 0, [s(0, rgba(120, 60, 20, 0.42)), s(0.1, rgba(255, 210, 150, 0.12)), s(0.3, rgba(255, 240, 210, 0.08)), s(0.62, rgba(40, 14, 4, 0.05)), s(0.88, rgba(60, 24, 8, 0.2)), s(1, rgba(150, 76, 30, 0.45))]))
        p.fillRect(-90, top, 180, depth + 40, linear(0, top, 0, glassFloor + 20, [s(0, rgba(60, 24, 8, 0)), s(1, rgba(60, 24, 8, 0.22))]))
        p.restore()

        if sugarLeft > 0.02 { drawSugarBed(p, sugarLeft) }
        // Ice that is under the surface.
        for cube in st.ice {
            if cube.landed && (cube.depth > 0 || covered) {
                p.save()
                p.alpha(0.42)
                drawIceCube(p, cube.x, cube.y, cube.size, cube.angle)
                p.restore()
            }
        }
        drawSurface(p, st, top, mr, mg, mb)
    } else if sugarLeft > 0.02 {
        drawSugarBed(p, sugarLeft)
    }
    for cube in st.ice {
        if cube.delay > 0 { continue }
        if !cube.landed || (cube.depth < 10 && !covered) {
            p.save()
            if cube.landed { p.alpha(0.86) }
            drawIceCube(p, cube.x, cube.y, cube.size, cube.angle)
            p.restore()
        }
    }
    if st.iceCream > 0 { drawIceCreamBall(p, 0, st.iceCreamY, 34) }
    drawFalling(p, st, top)
}

/// A soft, wavy sheet that sits on a layer boundary and reaches `lift` above it.
func drawWave(_ p: Pen, _ y: CGFloat, _ lift: CGFloat, _ time: CGFloat, _ u: CGFloat) {
    let r: CGFloat = innerR(y)
    p.begin()
    for i in 0..<17 {
        let v: CGFloat = CGFloat(i) / 8 - 1
        let dip: CGFloat = root(max(0, 1 - v * v)) * r * flat
        let slow: CGFloat = v * 5 + time * 0.5 + u * 1.6
        let fast: CGFloat = v * 11 - time * 0.6 + u
        let wave: CGFloat = sine(slow) * 3 + sine(fast) * 1.5
        let yy: CGFloat = y + dip - lift + wave * (1 - u * 0.6)
        if i == 0 {
            p.move(-r, yy)
        } else {
            p.line(v * r, yy)
        }
    }
    p.line(r, y + 2)
    p.arc(0, y + 2, r, r * flat, 0, pi, false)
    p.close()
}

func drawSugarBed(_ p: Pen, _ left: CGFloat) {
    let dice = Dice(8)
    for i in 0..<70 {
        let a: CGFloat = dice.next() * pi
        let q: CGFloat = root(dice.next())
        let size: CGFloat = 0.8 + dice.next() * 1.1
        if CGFloat(i) / 70 < left {
            p.ell(cosine(a) * q * 50, glassFloor + sine(a) * q * 18 - 2, size, size)
            p.fill(rgba(255, 250, 238, 0.9))
        }
    }
}

func drawSurface(_ p: Pen, _ st: Stage, _ y: CGFloat, _ mr: CGFloat, _ mg: CGFloat, _ mb: CGFloat) {
    var r: CGFloat = 50
    var g: CGFloat = 21
    var b: CGFloat = 9
    var topRank: Int = 0
    for layer in st.layers {
        // The highest layer covers the one below as it grows.
        let cover: CGFloat = clamp(layer.amount * 3, 0, 1)
        r = lerp(r, layer.r, cover)
        g = lerp(g, layer.g, cover)
        b = lerp(b, layer.b, cover)
        if layer.amount > 0.3 { topRank = layer.rank }
    }
    r = lerp(r, mr, st.mix)
    g = lerp(g, mg, st.mix)
    b = lerp(b, mb, st.mix)
    let rx: CGFloat = innerR(y)
    let ry: CGFloat = rx * flat + sine(st.clock * 11) * st.wobble * 0.9
    let creamy: Bool = topRank > 10 && st.mix < 0.5
    p.save()
    p.ell(0, y, rx, ry)
    p.clip()
    // Light in the middle, darker and warmer where it meets the glass.
    let middle: Shade = rgba(r + 14, g + 12, b + 8, 1)
    let nearEdge: Shade = rgba(r * 0.93 + 20, g * 0.9 + 12, b * 0.85 + 4, 1)
    let edge: Shade = rgba(r * 0.7 + 60, g * 0.7 + 30, b * 0.7 + 10, 1)
    let skin: Shade = radial(-8, y - 4, 2, rx, [s(0, middle), s(0.6, rgba(r, g, b, 1)), s(0.92, nearEdge), s(1, edge)])
    p.fillRect(-rx, y - ry - 2, rx * 2, ry * 2 + 4, skin)
    if creamy {
        // Whipped cream has soft folds.
        let dice = Dice(topRank)
        for i in 0..<9 {
            let a: CGFloat = CGFloat(i) * 2.4
            let q: CGFloat = root(CGFloat(i) / 9) * 0.8
            let size: CGFloat = 15 + dice.next() * 9
            let foldX: CGFloat = cosine(a) * q * rx
            let foldY: CGFloat = y + sine(a) * q * ry
            p.ell(foldX, foldY + 1.5, size, size * 0.4)
            p.fill(rgba(r * 0.84, g * 0.78, b * 0.66, 0.3))
            p.ell(foldX - 1, foldY - 0.6, size * 0.92, size * 0.36)
            p.fill(rgba(r + 8, g + 10, b + 14, 0.85))
        }
        if topRank == 22 {
            for _ in 0..<40 {
                let a: CGFloat = dice.next() * tau
                let q: CGFloat = root(dice.next()) * 0.6
                p.ell(cosine(a) * q * rx, y + sine(a) * q * ry, 0.9, 0.7)
                p.fill(rgba(96, 48, 20, 0.7))
            }
        }
    }
    if st.stirSpeed > 0.2 {
        for j in 0..<3 {
            let a: CGFloat = st.stirAngle - CGFloat(j) * 0.9
            let share: CGFloat = 0.35 + CGFloat(j) * 0.2
            p.ellArc(0, y, rx * share, ry * share, a, a + 2.2)
            p.strokeRound(rgba(255, 240, 214, min(0.5, st.stirSpeed * 0.1)), 3)
        }
    }
    for ring in st.rings {
        for j in 0..<3 {
            let t: CGFloat = ring.age - CGFloat(j) * 0.13
            if t > 0 {
                let rad: CGFloat = 4 + t * 62
                let a: CGFloat = power(clamp(1 - t / 1.25, 0, 1), 1.6) * (0.62 - CGFloat(j) * 0.22)
                p.ell(ring.x, y + 0.8, rad, rad * flat)
                p.stroke(rgba(255, 226, 180, a), 1.7 - t * 0.7)
                p.ell(ring.x, y - 0.6, rad * 0.94, rad * 0.94 * flat)
                p.stroke(rgba(40, 14, 4, a * 0.5), 1.3)
            }
        }
    }
    p.save()
    p.translate(-rx * 0.42, y - ry * 0.34)
    p.rotate(-0.12)
    p.ell(0, 0, rx * 0.32, ry * 0.17)
    p.fill(rgba(255, 246, 220, creamy ? 0.5 : 0.32))
    p.restore()
    p.restore()
    p.ellArc(0, y, rx - 0.4, ry - 0.3, 0.06, pi - 0.06)
    p.stroke(rgba(min(255, r + 90), min(255, g + 80), min(255, b + 60), 0.8), 1.5)
}

/// Drops, splashes and whatever is being poured in from above.
func drawFalling(_ p: Pen, _ st: Stage, _ top: CGFloat) {
    for d in st.drops {
        let stretch: CGFloat = clamp(d.vy / 210, 1, 1.9)
        p.begin()
        let tipY: CGFloat = d.y - d.r * 1.5 * stretch
        let neckY: CGFloat = d.y - d.r * 0.8 * stretch
        let sideY: CGFloat = d.y - d.r * 0.4
        let roundY: CGFloat = d.y + d.r * 0.15
        let neck: CGFloat = d.r * 0.4
        p.move(d.x, tipY)
        p.cubic(d.x + neck, neckY, d.x + d.r, sideY, d.x + d.r, roundY)
        p.arc(d.x, roundY, d.r, d.r, 0, pi, false)
        p.cubic(d.x - d.r, sideY, d.x - neck, neckY, d.x, tipY)
        p.close()
        p.fill(linear(d.x - d.r, 0, d.x + d.r, 0, [s(0, hex(0x8a4418)), s(0.45, hex(0x35140a)), s(1, hex(0x6e3010))]))
        p.ell(d.x - d.r * 0.35, d.y - d.r * 0.1, d.r * 0.24, d.r * 0.42)
        p.fill(rgba(255, 236, 204, 0.9))
    }
    for bead in st.beads {
        p.ell(bead.x, bead.y, bead.r, bead.r)
        p.fill(rgba(92, 42, 16, 0.9))
    }
    guard let item = st.pouringItem else { return }
    if item == .ice || item == .iceCream { return }
    let t: CGFloat = st.pourTime
    let shown: CGFloat = smooth(0, 0.2, t) * smooth(1.7, 1.5, t)
    let mouthY: CGFloat = -glassH - 62
    if st.pourFlow > 0.02 {
        if item == .sugar {
            for i in 0..<26 {
                let v: CGFloat = CGFloat(i) / 26
                let y: CGFloat = mouthY + (top - mouthY) * power(v, 1.2)
                p.ell(sine(CGFloat(i) * 7.3 + t * 40) * 5, y, 1.3, 1.3)
                p.fill(rgba(255, 252, 244, 0.95 * st.pourFlow))
            }
        } else if let layer = layerFor(item) {
            let w: CGFloat = 5.5 * st.pourFlow
            let end: CGFloat = min(top, lerp(mouthY, top + 10, clamp((t - 0.3) * 6, 0, 1)))
            p.begin()
            p.move(-w * 1.2, mouthY)
            p.cubic(-w * 0.7, mouthY + 40, -w * 0.6, end - 40, -w * 0.7, end)
            p.arc(0, end, w * 0.7, w * 0.4, pi, 0, true)
            p.cubic(w * 0.6, end - 40, w * 0.7, mouthY + 40, w * 1.2, mouthY)
            p.close()
            let left: Shade = rgba(layer.r * 0.86, layer.g * 0.8, layer.b * 0.7, 1)
            let lit: Shade = rgba(layer.r + 6, layer.g + 10, layer.b + 16, 1)
            let right: Shade = rgba(layer.r * 0.8, layer.g * 0.74, layer.b * 0.64, 1)
            p.fill(linear(-w, 0, w, 0, [s(0, left), s(0.35, lit), s(1, right)]))
        }
    }
    p.save()
    p.alpha(shown)
    p.translate(28, mouthY - 22)
    p.rotate(-smooth(0.05, 0.4, t) * 1.05)
    p.scale(1.15, 1.15)
    drawJar(p, item)
    p.restore()
}

func drawIceCreamBall(_ p: Pen, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
    let dice = Dice(5)
    for i in 0..<9 {
        let a: CGFloat = CGFloat(i) / 8 * pi
        let dx: CGFloat = cosine(a) * r * 0.94
        let dy: CGFloat = r * 0.42 + sine(a) * r * 0.24
        p.ell(x + dx, y + dy, r * 0.26, r * 0.2)
        p.fill(hex(0xf3dfae))
    }
    p.ell(x, y, r, r * 0.92)
    p.fill(radial(x - r * 0.3, y - r * 0.35, 1, r * 1.35, [s(0, hex(0xfffbec)), s(0.5, hex(0xfbedc6)), s(1, hex(0xd9b878))]))
    for _ in 0..<16 {
        let a: CGFloat = dice.next() * tau
        let q: CGFloat = root(dice.next()) * 0.8
        let dx: CGFloat = cosine(a) * q * r
        let dy: CGFloat = sine(a) * q * r * 0.9
        p.ellArc(x + dx, y + dy, 3 + dice.next() * 4, 2, 0.2, 2.6)
        p.strokeRound(rgba(206, 168, 104, 0.45), 1.2)
    }
}

// MARK: Jars

/// Icon for an ingredient, about 60 units square, centred on the origin.
func drawJar(_ p: Pen, _ kind: Ingredient) {
    switch kind {
    case .condensedMilk:
        p.save()
        p.translate(0, 24)
        p.scale(0.78, 0.78)
        drawMilkCan(p)
        p.restore()
    case .sugar:
        drawPot(p, hex(0xfdf8ec), hex(0xc8643c), hex(0xe9885c))
        let dice = Dice(3)
        for _ in 0..<26 {
            let x: CGFloat = (dice.next() * 2 - 1) * 17
            let y: CGFloat = (dice.next() * 2 - 1) * 4
            p.ell(x, y - 15, 1.2, 1)
            p.fill(rgba(214, 196, 160, 0.9))
        }
    case .ice:
        p.ell(0, 20, 26, 7)
        p.fill(rgba(30, 60, 66, 0.25))
        drawBlock(p, -11, 9, 25, -0.18)
        drawBlock(p, 13, 10, 23, 0.22)
        drawBlock(p, 1, -10, 25, 0.06)
    case .freshMilk:
        drawBottle(p, hex(0xfbf6ea), hex(0x3a78b4))
    case .saltedCream:
        drawBowl(p, hex(0xfcf3de), hex(0x3f7f8c), hex(0x67a7b0))
        for i in 0..<5 {
            p.roundRect(-14 + CGFloat(i) * 6.4, -13 + CGFloat(i % 2) * 4, 3.4, 3.4, 0.6)
            p.fill(hex(0xffffff))
            p.stroke(rgba(120, 140, 150, 0.7), 0.7)
        }
    case .eggCream:
        drawBowl(p, hex(0xf8d274), hex(0xb8482f), hex(0xdc7450))
        p.ell(5, -9, 7, 3.4)
        p.fill(hex(0xf0a32e))
        p.ell(3.4, -10, 2.4, 1.2)
        p.fill(rgba(255, 255, 240, 0.9))
    case .coconutCream:
        p.ell(0, 21, 25, 7)
        p.fill(rgba(30, 40, 30, 0.25))
        p.ell(0, 3, 26, 21)
        p.fill(radial(-6, -4, 2, 34, [s(0, hex(0xa9743f)), s(0.6, hex(0x74451f)), s(1, hex(0x452610))]))
        for i in 0..<12 {
            let a: CGFloat = 0.25 + CGFloat(i) / 11 * 2.64
            p.begin()
            p.move(cosine(a) * 24, 2 + sine(a) * 18)
            p.line(cosine(a) * 17, 4 + sine(a) * 12)
            p.strokeRound(rgba(214, 160, 100, 0.55), 1.2)
        }
        p.ell(0, -6, 25, 12)
        p.fill(hex(0x6b3f1c))
        p.ell(0, -6, 22.5, 10.4)
        p.fill(hex(0xfffdf6))
        p.ell(0, -4.6, 15, 6.4)
        p.fill(hex(0xe9e2d0))
        p.ell(-3, -5.4, 8, 2.4)
        p.fill(rgba(255, 255, 255, 0.9))
    case .yogurt:
        drawPot(p, hex(0xfffdf8), hex(0xe8e0cf), hex(0xffffff))
        p.fillRect(-20, 0, 40, 8, rgba(90, 150, 190, 0.8))
        p.ell(-3, -16, 9, 3)
        p.fill(rgba(222, 212, 192, 0.8))
    case .avocado:
        p.ell(0, 21, 24, 6)
        p.fill(rgba(30, 40, 30, 0.25))
        p.save()
        p.rotate(0.35)
        p.begin()
        p.move(0, -27)
        p.cubic(12, -26, 13, -8, 20, 4)
        p.cubic(27, 20, 13, 27, 0, 27)
        p.cubic(-13, 27, -27, 20, -20, 4)
        p.cubic(-13, -8, -12, -26, 0, -27)
        p.close()
        p.fill(hex(0x37531f))
        p.scale(0.87, 0.89)
        p.fill(radial(0, 8, 4, 32, [s(0, hex(0xf0ec9e)), s(0.6, hex(0xd3dc78)), s(1, hex(0x8fb048))]))
        p.ell(0, 9, 10.5, 11)
        p.fill(radial(-3, 5, 1, 14, [s(0, hex(0xc08a52)), s(1, hex(0x6d4020))]))
        p.ell(-3.4, 4.6, 2.6, 2)
        p.fill(rgba(255, 240, 214, 0.7))
        p.restore()
    case .iceCream:
        p.begin()
        p.move(-24, 4)
        p.cubic(-20, 26, 20, 26, 24, 4)
        p.close()
        p.fill(linear(-24, 0, 24, 0, [s(0, hex(0xd9e8e4)), s(0.3, hex(0xffffff)), s(1, hex(0xa9c4c0))]))
        p.fillRect(-13, 22, 26, 4, hex(0xb4ccc8))
        drawIceCreamBall(p, 0, -6, 19)
        p.ell(0, -23, 4.6, 4.6)
        p.fill(hex(0xc93a34))
        p.ell(-1.4, -24.4, 1.4, 1.2)
        p.fill(rgba(255, 255, 255, 0.8))
    }
}

func drawBlock(_ p: Pen, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ angle: CGFloat) {
    p.save()
    p.translate(x, y)
    p.rotate(angle)
    p.roundRect(-size / 2, -size / 2, size, size, 6)
    p.fill(linear(-size / 2, -size / 2, size / 2, size / 2, [s(0, hex(0xf6fdff)), s(0.5, hex(0xb9dde6)), s(1, hex(0xe2f4f7))]))
    p.stroke(rgba(255, 255, 255, 0.95), 1.6)
    p.roundRect(-size * 0.26, -size * 0.26, size * 0.52, size * 0.52, 3.4)
    p.fill(rgba(255, 255, 255, 0.4))
    p.restore()
}

/// Small glazed pot with something in it.
func drawPot(_ p: Pen, _ inside: Shade, _ dark: Shade, _ light: Shade) {
    p.ell(0, 21, 24, 6)
    p.fill(rgba(40, 30, 20, 0.25))
    p.begin()
    p.move(-21, -15)
    p.cubic(-26, 6, -22, 22, -13, 23)
    p.quad(0, 27, 13, 23)
    p.cubic(22, 22, 26, 6, 21, -15)
    p.close()
    p.fill(linear(-24, 0, 24, 0, [s(0, dark), s(0.3, light), s(1, dark)]))
    p.ell(0, -15, 22, 8)
    p.fill(light)
    p.ell(0, -15, 19, 6.2)
    p.fill(inside)
}

func drawBowl(_ p: Pen, _ inside: Shade, _ dark: Shade, _ light: Shade) {
    p.ell(0, 21, 20, 5)
    p.fill(rgba(40, 30, 20, 0.25))
    p.begin()
    p.move(-28, -8)
    p.cubic(-25, 14, -14, 21, -9, 21)
    p.line(9, 21)
    p.cubic(14, 21, 25, 14, 28, -8)
    p.close()
    p.fill(linear(-28, 0, 28, 0, [s(0, dark), s(0.3, light), s(1, dark)]))
    p.ell(0, -8, 28, 10)
    p.fill(light)
    p.ell(0, -8, 25, 8.2)
    p.fill(inside)
    p.begin()
    p.move(-15, -9)
    p.cubic(-12, -22, 0, -13, -2, -22)
    p.cubic(9, -18, 15, -13, 16, -8)
    p.close()
    p.fill(inside)
    p.begin()
    p.move(-10, -11)
    p.quad(-4, -17, -2, -20)
    p.strokeRound(rgba(255, 255, 255, 0.7), 1.8)
}

func drawBottle(_ p: Pen, _ inside: Shade, _ cap: Shade) {
    p.ell(0, 24, 17, 4.5)
    p.fill(rgba(40, 30, 20, 0.25))
    p.begin()
    p.move(-7, -21)
    p.line(-7, -13)
    p.cubic(-9, -7, -16, -6, -16, 3)
    p.line(-16, 20)
    p.quad(0, 28, 16, 20)
    p.line(16, 3)
    p.cubic(16, -6, 9, -7, 7, -13)
    p.line(7, -21)
    p.close()
    p.fill(inside)
    p.fill(linear(-16, 0, 16, 0, [s(0, rgba(110, 150, 160, 0.4)), s(0.25, rgba(255, 255, 255, 0.6)), s(0.5, rgba(255, 255, 255, 0)), s(1, rgba(100, 120, 130, 0.45))]))
    p.roundRect(-9, -28, 18, 8, 2.4)
    p.fill(cap)
}
