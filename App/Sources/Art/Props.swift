import SwiftUI

// Things made of metal, enamel and wood. Each is drawn around its own origin.

func metalStops() -> [Gradient.Stop] {
    return [
        s(0, hex(0x7c7a75)), s(0.07, hex(0xb9b5ab)), s(0.16, hex(0xfffdf4)), s(0.25, hex(0xd8d3c6)),
        s(0.36, hex(0x94918a)), s(0.47, hex(0xc9c5ba)), s(0.58, hex(0xeeebe0)), s(0.7, hex(0xa29e96)),
        s(0.82, hex(0x6d6b68)), s(0.92, hex(0xa7a59d)), s(1, hex(0x5f5e5c)),
    ]
}

/// Red enamel kettle. The origin is the tip of the spout.
func drawKettle(_ p: Pen) {
    // Handle and wooden grip.
    p.begin()
    p.move(72, -10)
    p.cubic(62, -96, 162, -96, 152, -10)
    p.strokeRound(hex(0x3b2a26), 5)
    p.begin()
    p.move(90, -68)
    p.quad(112, -80, 134, -68)
    p.strokeRound(hex(0x4a2814), 13)
    p.begin()
    p.move(90, -69)
    p.quad(112, -81, 134, -69)
    p.strokeRound(hex(0xa4683a), 10)
    p.begin()
    p.move(91, -72)
    p.quad(110, -83, 128, -75)
    p.strokeRound(rgba(255, 220, 166, 0.75), 2.4)

    // Spout.
    p.begin()
    p.move(66, 48)
    p.cubic(38, 48, 34, 18, 7, 4)
    p.line(-1, -1)
    p.line(7, -8)
    p.cubic(32, -4, 42, 12, 66, 10)
    p.close()
    p.fill(linear(26, -4, 40, 44, [s(0, hex(0xee7a58)), s(0.3, hex(0xcf4630)), s(0.75, hex(0x8c2219)), s(1, hex(0x6c1814))]))
    p.begin()
    p.move(12, -4)
    p.cubic(32, 0, 40, 14, 58, 14)
    p.strokeRound(rgba(255, 226, 196, 0.75), 2.2)
    p.begin()
    p.move(7, 4)
    p.line(-1, -1.5)
    p.line(7, -8)
    p.strokeRound(hex(0x2c1a19), 3)

    // Body.
    p.save()
    p.begin()
    p.move(78, -20)
    p.cubic(54, -10, 44, 22, 52, 50)
    p.quad(55, 62, 68, 64)
    p.quad(112, 70, 156, 64)
    p.quad(169, 62, 172, 50)
    p.cubic(180, 22, 170, -10, 146, -20)
    p.quad(112, -13, 78, -20)
    p.close()
    p.fill(radial(100, 14, 4, 84, [s(0, hex(0xf58a63)), s(0.25, hex(0xdd5437)), s(0.62, hex(0xb8351f)), s(0.88, hex(0x7c1d16)), s(1, hex(0x5c1513))]))
    p.clip()
    p.fillRect(40, 30, 140, 40, linear(0, 36, 0, 68, [s(0, rgba(150, 220, 200, 0)), s(1, rgba(158, 220, 200, 0.42))]))
    p.begin()
    p.move(70, -6)
    p.cubic(58, 8, 56, 26, 60, 40)
    p.cubic(66, 40, 68, 36, 68, 32)
    p.cubic(66, 18, 70, 4, 80, -6)
    p.close()
    p.fill(rgba(255, 244, 220, 0.72))
    p.ell(96, 2, 9, 5)
    p.fill(rgba(255, 240, 210, 0.35))
    p.begin()
    p.move(166, -4)
    p.cubic(174, 16, 172, 34, 168, 52)
    p.strokeRound(rgba(255, 190, 140, 0.35), 3)
    // A small painted flower.
    for i in 0..<6 {
        let a: CGFloat = CGFloat(i) / 6 * tau
        p.ell(122 + cosine(a) * 8, 28 + sine(a) * 8, 5, 5)
        p.fill(hex(0xf3d6ab))
    }
    p.ell(122, 28, 4.4, 4.4)
    p.fill(hex(0xe9a83c))
    p.begin()
    p.move(54, 58)
    p.quad(112, 74, 170, 58)
    p.strokeRound(rgba(40, 20, 20, 0.85), 3)
    p.restore()

    // Lid and knob.
    p.ell(112, -18, 35, 7)
    p.fill(hex(0x6f1a15))
    p.begin()
    p.move(79, -20)
    p.cubic(86, -36, 138, -36, 145, -20)
    p.quad(112, -12, 79, -20)
    p.close()
    p.fill(radial(104, -28, 2, 40, [s(0, hex(0xf69a72)), s(0.4, hex(0xd14a30)), s(1, hex(0x86221a))]))
    p.begin()
    p.move(88, -25)
    p.quad(98, -31, 112, -31)
    p.strokeRound(rgba(255, 238, 210, 0.65), 2)
    p.ell(112, -37, 7, 6)
    p.fill(radial(110, -39, 0, 9, [s(0, hex(0x8f8078)), s(0.5, hex(0x3c2f2d)), s(1, hex(0x1d1515))]))
}

/// Aluminium phin: plate and chamber. The origin is the centre of the plate.
func drawPhinBody(_ p: Pen) {
    let dice = Dice(12)
    p.ell(0, 5, 93, 34)
    p.fill(hex(0x55534f))
    p.ell(0, 2, 94, 34.5)
    p.fill(linear(-94, 0, 94, 0, metalStops()))
    p.ell(0, 0, 90, 32)
    p.fill(linear(-90, -14, 80, 22, [s(0, hex(0xf8f5ea)), s(0.3, hex(0xc4c0b5)), s(0.55, hex(0x8f8c85)), s(0.8, hex(0xcfcabd)), s(1, hex(0xeae6da))]))
    p.ellArc(0, 0.6, 92.4, 33.2, 0.5, 2.9)
    p.stroke(rgba(255, 255, 248, 0.95), 1.5)
    p.ellArc(0, 1, 84, 29, 0.1, 3.04)
    p.stroke(rgba(60, 56, 52, 0.5), 1.6)
    p.ell(20, 14, 60, 13)
    p.fill(rgba(110, 176, 158, 0.2))
    p.ell(9, 3, 77, 26.5)
    p.fill(rgba(42, 34, 34, 0.45))

    // Chamber wall.
    p.save()
    p.begin()
    p.move(-75, -98)
    p.line(-70, -2)
    p.arc(0, -2, 70, 25.9, pi, 0, true)
    p.line(75, -98)
    p.arc(0, -98, 75, 33.5, 0, pi, false)
    p.close()
    p.fill(linear(-75, 0, 75, 0, metalStops()))
    p.clip()
    var y: CGFloat = -98
    while y < 26 {
        let light: Bool = dice.next() > 0.5
        let strength: CGFloat = dice.next()
        p.ellArc(0, y, lerp(75, 70, (y + 98) / 96), 32, 0, pi)
        p.stroke(light ? rgba(255, 255, 255, strength * 0.16) : rgba(40, 36, 34, strength * 0.13), 0.8)
        y += 1.6
    }
    p.fillRect(-75, -98, 75, 140, linear(-75, 0, 0, 0, [s(0, rgba(236, 170, 70, 0.42)), s(0.55, rgba(240, 190, 100, 0.1)), s(1, rgba(240, 190, 100, 0))]))
    p.fillRect(0, -98, 75, 140, linear(20, 0, 75, 0, [s(0, rgba(190, 70, 40, 0)), s(0.6, rgba(190, 80, 50, 0.18)), s(1, rgba(120, 50, 40, 0.1))]))
    p.fillRect(-75, -20, 150, 50, linear(0, -20, 0, 26, [s(0, rgba(70, 60, 58, 0)), s(1, rgba(56, 58, 56, 0.55))]))
    let rings: [[CGFloat]] = [[-46, 72.5], [-39, 72]]
    for ring in rings {
        p.ellArc(0, ring[0], ring[1], 29.5, 0, pi)
        p.stroke(rgba(50, 46, 44, 0.42), 1.6)
        p.ellArc(0, ring[0] + 1.8, ring[1], 29.5, 0, pi)
        p.stroke(rgba(255, 255, 250, 0.7), 1.2)
    }
    p.fillRect(-54, -98, 7, 130, rgba(255, 255, 248, 0.5))
    p.restore()

    // Rolled rim. What is inside is painted live on top of the dark hole.
    p.ell(0, -98, 76.5, 34.5)
    p.fill(linear(-76, 0, 76, 0, metalStops()))
    p.ell(0, -98.8, 75, 33)
    p.fill(linear(-76, -120, 76, -80, [s(0, hex(0xfffef6)), s(0.4, hex(0xd5d0c3)), s(0.7, hex(0x9d9990)), s(1, hex(0xe6e1d4))]))
    p.ell(0, -98, 71, 31)
    p.fill(hex(0x57524c))
}

/// Phin lid with a knob. The origin is the centre of its bottom edge.
func drawPhinLid(_ p: Pen) {
    p.ell(0, 3, 77, 33.5)
    p.fill(hex(0x5d5b57))
    p.begin()
    p.move(-77, -5)
    p.line(-77, 2)
    p.arc(0, 2, 77, 33.5, pi, 0, true)
    p.line(77, -5)
    p.close()
    p.fill(linear(-78, 0, 78, 0, metalStops()))
    p.ell(0, -5, 77, 33.5)
    p.fill(linear(-70, -30, 60, 26, [s(0, hex(0xfffdf2)), s(0.22, hex(0xdcd7ca)), s(0.42, hex(0xa5a199)), s(0.6, hex(0xd9d4c8)), s(0.78, hex(0xf4f1e6)), s(1, hex(0xa9a59c))]))
    p.ellArc(0, -4.4, 76, 32.8, 0.3, 2.9)
    p.stroke(rgba(255, 255, 250, 0.9), 1.3)
    p.ell(0, -6, 56, 23.5)
    p.stroke(rgba(70, 66, 60, 0.42), 1.6)
    p.ell(0, -8, 54, 22.5)
    p.fill(linear(-56, -28, 50, 14, [s(0, hex(0xcbc6ba)), s(0.3, hex(0xfffef6)), s(0.55, hex(0xc2bdb1)), s(1, hex(0x8e8a83))]))
    p.ell(-28, -10, 26, 12)
    p.fill(rgba(236, 176, 84, 0.2))
    p.ell(26, 0, 28, 10)
    p.fill(rgba(100, 170, 150, 0.2))
    p.ell(6, -6, 16, 6.4)
    p.fill(rgba(40, 34, 32, 0.42))
    p.fillRect(-5, -18, 10, 11, hex(0x2a2020))
    p.ell(0, -7, 5, 2)
    p.fill(hex(0x2a2020))
    p.ell(0, -21, 13, 9.5)
    p.fill(radial(-3, -24, 1, 17, [s(0, hex(0xa8978c)), s(0.3, hex(0x584643)), s(1, hex(0x1c1313))]))
    p.ell(-5, -25.5, 3.6, 1.8)
    p.fill(rgba(255, 246, 226, 0.85))
}

/// Top of the dry coffee bed.
func drawGrounds(_ p: Pen) {
    let dice = Dice(33)
    p.save()
    p.ell(0, 0, 70, 30.5)
    p.clip()
    p.fillRect(-72, -32, 144, 64, radial(-6, -4, 4, 74, [s(0, hex(0x8a5836)), s(0.55, hex(0x613820)), s(1, hex(0x371c10))]))
    let tones: [Shade] = [rgba(36, 16, 8, 0.75), rgba(158, 104, 64, 0.62), rgba(92, 52, 30, 0.85), rgba(204, 150, 100, 0.4)]
    for _ in 0..<1100 {
        let a: CGFloat = dice.next() * tau
        let q: CGFloat = root(dice.next())
        let tone: Int = dice.pick(4)
        let size: CGFloat = dice.next()
        let x: CGFloat = cosine(a) * q * 70
        let y: CGFloat = sine(a) * q * 30
        p.ell(x, y, 0.6 + size * 1.2, 0.5 + size * 0.8)
        p.fill(tones[tone])
    }
    p.restore()
}

/// Wooden scoop. The origin is the lip that the coffee falls from.
func drawScoop(_ p: Pen, _ load: CGFloat) {
    p.begin()
    p.move(66, -4)
    p.quad(110, -20, 178, -26)
    p.strokeRound(hex(0x4a2814), 15)
    p.begin()
    p.move(66, -5)
    p.quad(110, -21, 178, -27)
    p.strokeRound(linear(60, -30, 180, 0, [s(0, hex(0xb9793f)), s(0.5, hex(0xd29a58)), s(1, hex(0xa1642f))]), 12)
    p.begin()
    p.move(74, -9)
    p.quad(116, -24, 172, -30)
    p.strokeRound(rgba(255, 232, 184, 0.7), 2)
    // Bowl.
    p.begin()
    p.move(-2, -8)
    p.cubic(4, 34, 66, 34, 74, -8)
    p.close()
    p.fill(linear(0, -8, 20, 30, [s(0, hex(0xd9a462)), s(0.5, hex(0xb0713a)), s(1, hex(0x6d3d1b))]))
    p.ell(36, -8, 38, 10)
    p.fill(hex(0x7b4722))
    p.ell(36, -7.5, 34, 7.6)
    p.fill(hex(0x4a2712))
    if load > 0.02 {
        p.begin()
        p.move(3, -7)
        p.cubic(18, -8 - 26 * load, 54, -8 - 26 * load, 69, -7)
        p.arc(36, -7.5, 33, 7, 0, pi, false)
        p.close()
        p.fill(radial(30, -14, 2, 42, [s(0, hex(0x8a5836)), s(0.6, hex(0x5a321c)), s(1, hex(0x371c10))]))
        let dice = Dice(4)
        for _ in 0..<46 {
            let u: CGFloat = dice.next() * 2 - 1
            let v: CGFloat = dice.next()
            let heap: CGFloat = (1 - u * u) * 17 * load
            p.ell(36 + u * 28, -6 - heap * v, 1.2, 1)
            p.fill(dice.next() > 0.5 ? rgba(196, 140, 92, 0.6) : rgba(36, 16, 8, 0.7))
        }
    }
    p.ellArc(36, -8, 38, 10, 0.2, 2.9)
    p.stroke(rgba(255, 226, 172, 0.7), 1.6)
}

/// Long spoon for stirring. The origin is the middle of its bowl.
func drawLongSpoon(_ p: Pen) {
    p.begin()
    p.move(2, -8)
    p.line(34, -262)
    p.strokeRound(hex(0x6f7a78), 6)
    p.begin()
    p.move(1.4, -8)
    p.line(33.4, -262)
    p.strokeRound(hex(0xd9e2dc), 3.8)
    p.ell(0, 4, 11, 17)
    p.fill(hex(0x69736f))
    p.ell(-0.6, 3.4, 9.6, 15.6)
    p.fill(linear(-10, -10, 10, 16, [s(0, hex(0xf7fbf5)), s(0.5, hex(0xb7c2bc)), s(1, hex(0x7f8b87))]))
}

func drawBean(_ p: Pen, _ x: CGFloat, _ y: CGFloat, _ angle: CGFloat) {
    p.ell(x + 3, y + 3, 7, 3.6)
    p.fill(rgba(14, 38, 40, 0.35))
    p.save()
    p.translate(x, y)
    p.rotate(angle)
    p.ell(0, 0, 7, 4.8)
    p.fill(radial(-1, -1, 0, 8, [s(0, hex(0xa5663c)), s(0.5, hex(0x6b3a20)), s(1, hex(0x371a0e))]))
    p.begin()
    p.move(-6, 0.4)
    p.cubic(-2, -2.4, 2, 2.4, 6, -0.4)
    p.stroke(hex(0x2a1209), 1.1)
    p.restore()
}

/// Unbranded tin of condensed milk. The origin is the centre of its base.
func drawMilkCan(_ p: Pen) {
    let r: CGFloat = 34
    let ry: CGFloat = 12.2
    let h: CGFloat = 66
    p.save()
    p.begin()
    p.move(-r, -h)
    p.line(-r, 0)
    p.arc(0, 0, r, ry, pi, 0, true)
    p.line(r, -h)
    p.arc(0, -h, r, ry, 0, pi, false)
    p.close()
    p.fill(hex(0xf5ecd4))
    p.clip()
    p.begin()
    p.move(-r, -h + 6)
    p.line(-r, -h + 21)
    p.arc(0, -h + 21, r, ry, pi, 0, true)
    p.line(r, -h + 6)
    p.arc(0, -h + 6, r, ry, 0, pi, false)
    p.close()
    p.fill(hex(0x2f6fa8))
    p.begin()
    p.move(-r, -9)
    p.line(-r, 4)
    p.arc(0, 4, r, ry, pi, 0, true)
    p.line(r, -9)
    p.arc(0, -9, r, ry, 0, pi, false)
    p.close()
    p.fill(hex(0xc8432f))
    for i in 0..<5 {
        let a: CGFloat = CGFloat(i) / 5 * tau - 0.3
        p.ell(-4 + cosine(a) * 7, -20 + sine(a) * 7, 5, 5)
        p.fill(hex(0xe07a92))
    }
    p.ell(-4, -20, 3.4, 3.4)
    p.fill(hex(0xf3c14c))
    p.fillRect(-r, -h - 20, r * 2, h + 50, linear(-r, 0, r, 0, [s(0, rgba(60, 30, 20, 0.3)), s(0.18, rgba(255, 255, 255, 0.12)), s(0.32, rgba(255, 255, 255, 0.55)), s(0.46, rgba(255, 255, 255, 0)), s(0.75, rgba(50, 26, 20, 0.28)), s(1, rgba(40, 20, 20, 0.55))]))
    p.restore()
    p.ell(0, -h, r + 1, ry + 0.6)
    p.fill(hex(0x8d8a82))
    p.ell(0, -h, r - 1.5, ry - 1)
    p.fill(linear(-r, -h, r, -h, [s(0, hex(0xcfc9bb)), s(0.35, hex(0xfffdf3)), s(0.7, hex(0xb1aca0)), s(1, hex(0xe0dac9))]))
    p.ell(0, -h + 0.8, r - 6, ry - 3)
    p.stroke(rgba(80, 76, 70, 0.55), 1)
    p.ell(-14, -h + 2, 4, 1.8)
    p.fill(hex(0x3b332c))
    p.ell(16, -h - 2, 3.4, 1.5)
    p.fill(hex(0x3b332c))
    p.ell(-17, -h + 3.4, 4.4, 1.6)
    p.fill(hex(0xf7e6c0))
}

/// Small spoon lying on the table.
func drawTeaSpoon(_ p: Pen) {
    p.begin()
    p.move(-8, 0)
    p.quad(34, -5, 74, 2)
    p.strokeRound(hex(0x6f7a78), 6.4)
    p.begin()
    p.move(-8, -0.6)
    p.quad(34, -5.6, 74, 1.4)
    p.strokeRound(hex(0xd9e2dc), 4.6)
    p.begin()
    p.move(0, -2)
    p.quad(34, -7, 72, 0)
    p.strokeRound(hex(0xffffff), 1.2)
    p.ell(-26, 1.2, 23, 11.5)
    p.fill(hex(0x69736f))
    p.ell(-26, 0, 22, 10.5)
    p.fill(linear(-46, -10, -10, 10, [s(0, hex(0x7f8b87)), s(0.45, hex(0xcfdad4)), s(0.75, hex(0xf7fbf5)), s(1, hex(0xa7b3ad))]))
    p.ell(-20, 3, 9, 3)
    p.fill(rgba(255, 240, 196, 0.75))
}
