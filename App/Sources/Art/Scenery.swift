import SwiftUI

// The morning street and the painted table. Painted once per screen size.
// `vw` and `vh` are the size of the view in design units.

/// Street wall, shutters and plants. Shown out of focus.
func drawStreet(_ p: Pen, _ vw: CGFloat, _ vh: CGFloat, _ edge: CGFloat, _ k: CGFloat) {
    let dice = Dice(7)
    let cx: CGFloat = vw / 2
    let ground: CGFloat = edge - 74 * k

    p.fillRect(0, 0, vw, vh, linear(0, 0, vw, ground, [s(0, hex(0xfbdc92)), s(0.45, hex(0xedbb5c)), s(1, hex(0xcf8f3b))]))
    for _ in 0..<40 {
        let light: Bool = dice.next() > 0.5
        let x: CGFloat = dice.next() * vw
        let y: CGFloat = dice.next() * ground
        p.ell(x, y, 20 + dice.next() * 70, 14 + dice.next() * 46)
        p.fill(light ? rgba(255, 236, 176, 0.14) : rgba(150, 84, 30, 0.09))
    }

    // Green louvred shutters, half open.
    let wx: CGFloat = cx - 192
    let wy: CGFloat = vh * 0.1
    let ww: CGFloat = 150
    let wh: CGFloat = ground - wy - vh * 0.1
    p.fillRect(wx - 9, wy - 10, ww + 18, wh + 20, hex(0xf7e6bd))
    p.fillRect(wx, wy, ww, wh, linear(wx, wy, wx + ww, wy + wh, [s(0, hex(0x6b4630)), s(1, hex(0x2f1d17))]))
    let leaves: [[CGFloat]] = [[wx, 62], [wx + ww - 50, 50]]
    for leaf in leaves {
        p.fillRect(leaf[0], wy, leaf[1], wh, linear(leaf[0], 0, leaf[0] + leaf[1], 0, [s(0, hex(0x4f9079)), s(1, hex(0x2f6a5a))]))
        var y: CGFloat = wy + 14
        while y < wy + wh - 12 {
            p.fillRect(leaf[0] + 8, y + 7, leaf[1] - 16, 7, rgba(16, 58, 48, 0.55))
            p.fillRect(leaf[0] + 8, y, leaf[1] - 16, 5, rgba(178, 222, 190, 0.5))
            y += 19
        }
    }
    p.ell(wx + 81, wy + wh * 0.3, 11, 11)
    p.fill(rgba(255, 205, 110, 0.9))

    // Skirting and pavement.
    p.fillRect(0, ground - 34, vw, 40, hex(0xa9673a))
    p.fillRect(0, ground, vw, vh, linear(0, ground, 0, edge + 30, [s(0, hex(0xcdb08c)), s(1, hex(0xe6cda6))]))

    // Potted plant.
    p.fillRect(cx + 118, ground - 38, 66, 62, hex(0xb1512f))
    p.fillRect(cx + 114, ground - 44, 74, 14, hex(0xd06f42))
    let greens: [Shade] = [hex(0x2f6b3b), hex(0x4c8d43), hex(0x7db04d), hex(0xb9cf62)]
    for _ in 0..<46 {
        let a: CGFloat = -pi * (0.06 + dice.next() * 0.88)
        let l: CGFloat = 30 + dice.next() * 96
        let tone: Int = dice.pick(4)
        p.save()
        let dx: CGFloat = cosine(a) * l * 0.72
        let dy: CGFloat = sine(a) * l
        p.translate(cx + 150 + dx, ground - 46 + dy)
        p.rotate(a)
        p.ell(0, 0, 19, 7)
        p.fill(greens[tone])
        p.restore()
    }

    // Low plastic stool.
    let sx: CGFloat = cx - 122
    let sy: CGFloat = ground + 2
    let legs: [[CGFloat]] = [[-30, -42], [30, 42], [-12, -16], [12, 16]]
    for leg in legs {
        p.begin()
        p.move(sx + leg[0], sy)
        p.line(sx + leg[1], sy + 66)
        p.strokeRound(hex(0x1f5fa0), 11)
    }
    p.fillRect(sx - 40, sy - 4, 80, 13, hex(0x2a76bd))
    p.ell(sx, sy - 5, 41, 11)
    p.fill(hex(0x5fa8e4))

    // Bougainvillea hanging in from the top.
    let petals: [Shade] = [hex(0x3c7440), hex(0x5f9b48), hex(0x2c5c37), hex(0xd63a76), hex(0xef6796), hex(0xb92a63), hex(0xf890ac)]
    for _ in 0..<150 {
        let x: CGFloat = vw - power(dice.next(), 1.7) * vw * 0.82
        let y: CGFloat = dice.next() * (16 + 118 * power(x / vw, 1.6)) - 8
        let tone: Int = dice.pick(7)
        p.ell(x, y, 6 + dice.next() * 10, 5 + dice.next() * 8)
        p.fill(petals[tone])
    }
    // Sun through leaves.
    for _ in 0..<20 {
        let r: CGFloat = 7 + dice.next() * 17
        let x: CGFloat = dice.next() * vw
        let y: CGFloat = dice.next() * ground * 0.9
        p.ell(x, y, r, r)
        p.fill(rgba(255, 246, 205, 0.13 + dice.next() * 0.26))
    }
}

/// Weathered planks from the back edge of the table to the bottom of the view.
func drawPlanks(_ p: Pen, _ vw: CGFloat, _ vh: CGFloat, _ edge: CGFloat) {
    let dice = Dice(21)
    let cx: CGFloat = vw / 2
    let depth: CGFloat = vh - edge
    let count: Int = Int(vw / 95) + 3
    p.fillRect(0, edge, vw, depth, linear(0, edge, 0, vh, [s(0, hex(0xa9d2c3)), s(0.4, hex(0x83b9aa)), s(1, hex(0x46796f))]))
    let tints: [Shade] = [rgba(255, 255, 240, 0.1), rgba(20, 70, 66, 0.09), rgba(240, 220, 160, 0.1)]
    for i in 0..<(count * 2) {
        let a: CGFloat = CGFloat(i - count) * 66 + 20
        let b: CGFloat = a + 66
        p.save()
        p.begin()
        p.move(cx + a * 0.74, edge)
        p.line(cx + b * 0.74, edge)
        p.line(cx + b * 1.42, vh)
        p.line(cx + a * 1.42, vh)
        p.close()
        p.fill(tints[i % 3])
        p.clip()
        for _ in 0..<34 {
            let u: CGFloat = lerp(a, b, dice.next())
            let t0: CGFloat = dice.next() * 0.9
            let t1: CGFloat = min(1, t0 + 0.1 + dice.next() * 0.4)
            let light: Bool = dice.next() > 0.5
            let strength: CGFloat = dice.next() * 0.2
            p.begin()
            p.move(cx + u * lerp(0.74, 1.42, t0), lerp(edge, vh, t0))
            p.line(cx + (u + 1) * lerp(0.74, 1.42, t1), lerp(edge, vh, t1))
            p.stroke(light ? rgba(238, 255, 244, strength) : rgba(18, 66, 60, strength), 0.4 + dice.next() * 1.2)
        }
        // Paint worn through to the wood, mostly along the edges.
        for _ in 0..<9 {
            let side: CGFloat = dice.next()
            let u: CGFloat = side < 0.35 ? a + dice.next() * 5 : (side < 0.7 ? b - dice.next() * 5 : lerp(a, b, dice.next()))
            let t: CGFloat = power(dice.next(), 0.8)
            let len: CGFloat = (4 + dice.next() * 16) * (0.5 + t)
            let wide: CGFloat = (1 + dice.next() * 2.2) * (0.5 + t)
            p.save()
            p.translate(cx + u * lerp(0.74, 1.42, t), lerp(edge, vh, t))
            p.rotate(angleOf(depth, u * 0.68))
            p.ell(0, 0, len, wide)
            p.fill(rgba(94, 56, 34, 0.55))
            p.ell(0, 0.5, len * 0.85, wide * 0.66)
            p.fill(rgba(176, 118, 74, 0.75))
            p.restore()
        }
        p.restore()
        p.begin()
        p.move(cx + a * 0.74, edge)
        p.line(cx + a * 1.42, vh)
        p.stroke(rgba(22, 48, 44, 0.75), 2)
        p.begin()
        p.move(cx + a * 0.74 + 1.8, edge)
        p.line(cx + a * 1.42 + 2.4, vh)
        p.stroke(rgba(232, 255, 240, 0.35), 1)
    }
    p.fillRect(0, edge, vw, depth, radial(cx - 70, edge + 60, 10, 300, [s(0, rgba(255, 233, 166, 0.55)), s(0.5, rgba(255, 222, 150, 0.2)), s(1, rgba(255, 220, 150, 0))]))
    p.fillRect(0, vh - 150, vw, 150, linear(0, vh - 150, 0, vh, [s(0, rgba(16, 40, 40, 0)), s(1, rgba(14, 34, 36, 0.62))]))
    p.fillRect(0, edge, vw, 1.6, rgba(255, 250, 220, 0.75))
}

func softSpot(_ p: Pen, _ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ angle: CGFloat, _ strength: CGFloat) {
    p.save()
    p.translate(x, y)
    p.rotate(angle)
    p.scale(1, ry / rx)
    p.ell(0, 0, rx, rx)
    p.fill(radial(0, 0, 0, rx, [s(0, rgba(16, 44, 46, strength)), s(0.55, rgba(16, 44, 46, strength * 0.72)), s(1, rgba(16, 44, 46, 0))]))
    p.restore()
}

/// Props that never move. The origin is the bottom centre of the glass.
func drawTableProps(_ p: Pen) {
    softSpot(p, 74, 14, 150, 36, 0.12, 0.5)
    softSpot(p, 4, 1, 82, 34, 0, 0.6)
    softSpot(p, -104, -52, 84, 24, 0.1, 0.6)
    softSpot(p, 134, 58, 58, 9, -0.42, 0.45)
    p.save()
    p.translate(-128, -62)
    drawMilkCan(p)
    p.restore()
    p.save()
    p.translate(134, 50)
    p.rotate(-0.42)
    drawTeaSpoon(p)
    p.restore()
    drawBean(p, 96, 88, 0.3)
    drawBean(p, 112, 97, 1.4)
    drawBean(p, 82, 100, 2.2)
    drawBean(p, -34, 98, 0.9)
    drawBean(p, 160, -20, 0.5)
}

/// Warm light from the sun and a gentle vignette over the whole picture.
func drawLight(_ p: Pen, _ vw: CGFloat, _ vh: CGFloat) {
    let reach: CGFloat = max(vw, vh)
    p.fillRect(0, 0, vw, vh, radial(-20, -10, 0, vh * 0.75, [s(0, rgba(255, 241, 190, 0.6)), s(0.35, rgba(255, 224, 150, 0.22)), s(1, rgba(255, 214, 130, 0))]))
    p.fillRect(0, 0, vw, vh, radial(vw / 2, vh * 0.52, reach * 0.34, reach * 0.74, [s(0, rgba(60, 24, 20, 0)), s(1, rgba(50, 20, 24, 0.42))]))
}
