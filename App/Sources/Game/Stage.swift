import SwiftUI
import PhinCore

// Everything that moves on the table, stepped once per frame.
//
// Coordinates are "stage units": the origin is the bottom centre of the glass
// and y is negative going up. The rules live in BrewSession; this class turns
// touches into calls on the session and keeps the moving parts in step with it.
// Like Art/, this file is also run by tools/preview.

let glassH: CGFloat = 205
let rimR: CGFloat = 76
let baseR: CGFloat = 58
let flat: CGFloat = 0.36
let glassFloor: CGFloat = -15
let openY: CGFloat = -303
let openRX: CGFloat = 71
let openRY: CGFloat = 31
let lineD: CGFloat = 9
/// Where the lid lies on the table until it is needed.
let lidHomeX: CGFloat = -126
let lidHomeY: CGFloat = 60

func glassR(_ y: CGFloat) -> CGFloat { return baseR + (rimR - baseR) * (-y / glassH) }
func innerR(_ y: CGFloat) -> CGFloat { return glassR(y) - 4.5 }

/// Short sounds and taps that the stage asks for.
enum Cue {
    case drop
    case caught
    case bubble
    case metal
    case metalSoft
    case reached
    case ice
    case plop
    case grain
    case served
}

/// The drawings that the game moves through.
enum Act {
    /// The open phin from a little above.
    case scoop
    /// The phin cut open, and below it the same phin from above.
    case pour
    /// Phin and glass, half cut open and half whole.
    case drip
    /// The glass from a little above.
    case add
    case stir
    case served
}

struct Droplet {
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    var r: CGFloat
    var age: CGFloat
}

struct WaterBit {
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    var w: CGFloat
    var z: CGFloat
    var starts: Bool
}

struct Bubble {
    var x: CGFloat
    var z: CGFloat
    var size: CGFloat
    var tone: CGFloat
    var life: CGFloat
    var age: CGFloat
    var r: CGFloat
}

struct Ring {
    var x: CGFloat
    var z: CGFloat
    var age: CGFloat
}

struct Puff {
    var x: CGFloat
    var y: CGFloat
    var age: CGFloat
    var life: CGFloat
    var r: CGFloat
    var seed: CGFloat
    var up: CGFloat
    var strength: CGFloat
}

struct IceCube {
    var x: CGFloat
    var y: CGFloat
    var vy: CGFloat
    var size: CGFloat
    var angle: CGFloat
    var depth: CGFloat
    var delay: CGFloat
    var landed: Bool
}

/// One layer of liquid in the glass. Heavier layers have a lower rank and sit deeper.
struct CupLayer {
    var rank: Int
    var full: CGFloat
    var amount: CGFloat
}

func layerFor(_ kind: Ingredient) -> CupLayer? {
    switch kind {
    case .condensedMilk: return CupLayer(rank: 0, full: 28, amount: 0)
    case .avocado: return CupLayer(rank: 1, full: 46, amount: 0)
    case .yogurt: return CupLayer(rank: 2, full: 40, amount: 0)
    case .freshMilk: return CupLayer(rank: 3, full: 40, amount: 0)
    case .coconutCream: return CupLayer(rank: 20, full: 34, amount: 0)
    case .saltedCream: return CupLayer(rank: 21, full: 28, amount: 0)
    case .eggCream: return CupLayer(rank: 22, full: 36, amount: 0)
    default: return nil
    }
}

func coffeeLayer(_ full: CGFloat) -> CupLayer {
    return CupLayer(rank: 10, full: full, amount: 0)
}

final class Stage {
    var session: BrewSession
    /// Reduce Motion: no camera moves and less drifting.
    var calm: Bool = false
    var cues: [Cue] = []

    var clock: CGFloat = 0
    var stepTime: CGFloat = 0
    var lastStep: BrewStep = .scoop

    // Touch
    var pressing: Bool = false
    var pressX: CGFloat = 0
    var pressY: CGFloat = 0
    var startX: CGFloat = 0
    var startY: CGFloat = 0
    /// Set by the accessibility action: the stage plays the current step by itself.
    var helping: Bool = false

    // Scoop
    var scoopX: CGFloat = 260
    var scoopY: CGFloat = -420
    var scoopTilt: CGFloat = 0
    var scoopFlow: CGFloat = 0
    var idle: CGFloat = 0
    var grains: [Droplet] = []
    var needsMore: Bool = false
    /// The coffee has reached the mark.
    var heaped: Bool = false

    // Kettle and water
    var kettleX: CGFloat = 280
    var kettleY: CGFloat = -493
    var tilt: CGFloat = 0
    var flow: CGFloat = 0
    var aimX: CGFloat = 0
    var aimZ: CGFloat = 0
    var stream: [WaterBit] = []
    var wasFlowing: Bool = false
    var landedAgo: CGFloat = 9
    var landX: CGFloat = 0
    var landZ: CGFloat = 0
    var wet: CGFloat = 0
    var agitate: CGFloat = 0
    var swirl: CGFloat = 0
    /// How far the coffee has turned under the water.
    var turned: CGFloat = 0
    var foam: [Bubble] = []
    var phinRings: [Ring] = []
    var splashes: [Droplet] = []
    var praisedAt: CGFloat = -9
    var praised: Bool = false

    // Lid and phin
    /// How far the lid still has to come down, from 1 to 0.
    var lidDrop: CGFloat = 1
    var lidOn: Bool = false
    var lidTime: CGFloat = 0
    var lidBounce: CGFloat = 0
    var phinLift: CGFloat = 0

    // Drip
    var brewTime: CGFloat = 0
    var nextDrop: CGFloat = 0.7
    var drops: [Droplet] = []
    var rings: [Ring] = []
    var beads: [Droplet] = []
    var wobble: CGFloat = 0
    /// Drops caught in a row by tapping as they land.
    var combo: Int = 0
    var landedAt: CGFloat = -9
    var tappedAt: CGFloat = -9
    var pressedAt: CGFloat = -9

    // Glass
    /// The deepest that a drink can stand in the glass.
    var brim: CGFloat = 166
    var layers: [CupLayer] = []
    var ice: [IceCube] = []
    var iceShare: CGFloat = 0
    var iceCream: CGFloat = 0
    var iceCreamY: CGFloat = -330
    var sugar: CGFloat = 0
    var queue: [Ingredient] = []
    var pouringItem: Ingredient? = nil
    var pourTime: CGFloat = 0
    var pourFlow: CGFloat = 0
    var settle: CGFloat = 0
    var mix: CGFloat = 0
    var stirAngle: CGFloat = 0
    var stirSpeed: CGFloat = 0
    var spoonIn: CGFloat = 0

    var steam: [Puff] = []
    var steamDebt: CGFloat = 0

    // Which drawing is shown, and how far it has replaced the one before it
    var scene: Act = .scoop
    var oldScene: Act = .scoop
    var sceneTime: CGFloat = 9
    var toStir: CGFloat = 0
    var toServed: CGFloat = 0

    // How the table under the finger is measured. It follows the steps, so a drag of
    // the same length always counts the same.
    var zoom: CGFloat = 1.04
    var focusY: CGFloat = -170

    let dripSeconds: CGFloat = 11
    let dropCount: CGFloat = 26
    /// How far a tap may be from the landing of a drop, in seconds.
    let catchWindow: CGFloat = 0.13

    init(session: BrewSession) {
        self.session = session
        self.layers = [coffeeLayer(40 + 52 * CGFloat(session.groundsGoal))]
    }

    /// Puts the finished drink in the glass at once, for a still picture.
    func finish(_ drink: Drink) {
        self.layers[0].amount = 1
        for item in drink.ingredients {
            self.pouringItem = item
            self.pourTime = 0
            while self.pouringItem != nil {
                self.pourItems(0.02)
                self.stepIce(0.02)
            }
        }
        for _ in 0..<120 { self.stepIce(0.02) }
        self.mix = drink.stirred ? 1 : 0
        if drink.stirred { self.sugar = 0 }
        self.iceCreamY = self.liquidTop() - 12
        self.wobble = 0
        self.rings = []
        self.cues = []
    }

    // MARK: Touch

    func press(_ x: CGFloat, _ y: CGFloat) {
        self.pressing = true
        self.helping = false
        self.pressX = x
        self.pressY = y
        self.startX = x
        self.startY = y
        self.pressedAt = self.clock
        self.tapDrop()
        if self.session.canPlaceLid && self.overLid(x, y) {
            self.placeLid()
        }
    }

    func drag(_ x: CGFloat, _ y: CGFloat) {
        if self.pressing && self.session.step == .stir {
            let moved: CGFloat = min(60, distance(x - self.pressX, y - self.pressY))
            self.stirBy(moved)
        }
        self.pressX = x
        self.pressY = y
    }

    func release() {
        self.pressing = false
    }

    /// Plays the current step without any precise touch. Used by VoiceOver and Switch Control.
    func help() {
        if self.session.canPlaceLid && self.session.water >= 0.93 {
            self.placeLid()
        } else {
            self.helping = true
        }
    }

    func overLid(_ x: CGFloat, _ y: CGFloat) -> Bool {
        let dx: CGFloat = (x - lidHomeX) / 92
        let dy: CGFloat = (y - lidHomeY + 6) / 54
        return dx * dx + dy * dy < 1
    }

    func placeLid() {
        guard self.session.placeLid() else { return }
        self.lidTime = 0
        self.pressing = false
        self.helping = false
        self.cues.append(.grain)
    }

    var readyToAdd: Bool {
        return self.session.step == .add && self.phinLift > 0.75
    }

    func add(_ kind: Ingredient) -> Bool {
        guard self.readyToAdd && self.session.add(kind) else { return false }
        self.queue.append(kind)
        self.settle = 0
        return true
    }

    func stirBy(_ distance: CGFloat) {
        self.session.stir(Double(distance / 760))
        self.stirSpeed = min(9, self.stirSpeed + distance * 0.09)
    }

    // MARK: Time

    func step(_ dt: CGFloat) {
        self.clock += dt
        self.stepTime += dt
        if self.session.step != self.lastStep {
            self.lastStep = self.session.step
            self.stepTime = 0
            self.idle = 0
            self.helping = false
            if self.session.step == .served { self.cues.append(.served) }
        }
        self.stepScoop(dt)
        self.stepKettle(dt)
        self.stepStream(dt)
        self.stepPhin(dt)
        self.stepLid(dt)
        self.stepDrip(dt)
        self.stepGlass(dt)
        self.stepSteam(dt)
        self.stepCamera(dt)
        self.stepScene(dt)
    }

    func stepScoop(_ dt: CGFloat) {
        let active: Bool = self.session.step == .scoop
        let goal: Double = self.session.groundsGoal
        if active && self.helping && self.session.grounds >= goal { self.helping = false }
        let pouring: Bool = active && (self.pressing || self.helping) && self.session.grounds < BrewSession.maxGrounds
        self.scoopX = approach(self.scoopX, active ? 4 : 330, active ? 6 : 4, dt)
        self.scoopY = approach(self.scoopY, active ? openY - (pouring ? 74 : 84) : -430, 6, dt)
        self.scoopTilt = approach(self.scoopTilt, pouring ? -0.55 : 0, 10, dt)
        self.scoopFlow = smooth(-0.3, -0.5, self.scoopTilt)
        if active && self.scoopFlow > 0.05 {
            self.session.addGrounds(Double(self.scoopFlow * dt * 0.42))
            self.idle = 0
            self.needsMore = false
            if !self.heaped && self.session.grounds >= goal - 0.03 {
                self.heaped = true
                self.cues.append(.reached)
            }
            for _ in 0..<3 {
                if rnd(0, 1) < self.scoopFlow * dt * 60 {
                    self.grains.append(Droplet(x: self.scoopX - 6 + rnd(-6, 9), y: self.scoopY + rnd(-4, 6), vx: rnd(-26, 10), vy: rnd(20, 60), r: rnd(0.8, 2), age: 0))
                }
            }
            if rnd(0, 1) < dt * 14 { self.cues.append(.grain) }
        }
        let floorY: CGFloat = openY + self.bedDepth()
        for i in 0..<self.grains.count {
            self.grains[i].age += dt
            self.grains[i].vy += 900 * dt
            self.grains[i].x += self.grains[i].vx * dt
            self.grains[i].y += self.grains[i].vy * dt
        }
        self.grains.removeAll { $0.y > floorY + 6 }

        // Letting go for a moment means "that is enough".
        if active && !pouring && self.session.grounds > 0 {
            self.idle += dt
            if self.idle > 0.7 && self.grains.isEmpty {
                if self.session.finishGrounds() {
                    // A finger still down from scooping a full phin must not start the kettle.
                    self.pressing = false
                } else {
                    self.needsMore = true
                }
            }
        }
    }

    /// Depth of the top of the coffee below the opening of the phin.
    func bedDepth() -> CGFloat {
        return lerp(58, 30, CGFloat(self.session.grounds)) - smooth(0, 1, self.wet) * 4
    }

    /// Depth of the water surface.
    func waterDepth() -> CGFloat {
        let water: CGFloat = CGFloat(self.session.water)
        if water <= 1 { return lerp(self.bedDepth(), lineD, water) }
        return lerp(lineD, -1, (water - 1) / 0.3)
    }

    func stepKettle(_ dt: CGFloat) {
        let now: BrewStep = self.session.step
        let active: Bool = now == .bloom || now == .fill
        if active && self.helping {
            let goal: Double = now == .bloom ? BrewSession.bloomGoal - 0.04 : 0.97
            if self.session.water >= goal { self.helping = false }
        }
        let pouring: Bool = active && (self.pressing || self.helping)
        var tx: CGFloat = 300
        var ty: CGFloat = openY - 190
        var tilted: CGFloat = 0
        var speed: CGFloat = 4
        if active && pouring {
            self.aimX = approach(self.aimX, self.helping ? 0 : clamp(self.pressX - self.startX, -46, 40), 14, dt)
            self.aimZ = approach(self.aimZ, self.helping ? 0 : clamp((self.pressY - self.startY) / 60, -0.55, 0.55), 14, dt)
            tx = 11 + self.aimX
            ty = openY - 76 + self.aimZ * 16
            tilted = -0.52
            speed = 11
        } else if active {
            self.aimX = approach(self.aimX, 0, 4, dt)
            self.aimZ = approach(self.aimZ, 0, 4, dt)
            tx = 25
            ty = openY - 82 + sine(self.clock * 1.5) * 2.5
            speed = 6
        }
        self.kettleX = approach(self.kettleX, tx, speed, dt)
        self.kettleY = approach(self.kettleY, ty, speed, dt)
        self.tilt = approach(self.tilt, tilted, pouring ? 9 : 12, dt)
        let near: CGFloat = smooth(70, 24, abs(self.kettleX - 11 - self.aimX))
        self.flow = smooth(-0.28, -0.46, self.tilt) * near
        if active && self.flow < 0.03 && self.stream.isEmpty { self.session.wait(Double(dt)) }
    }

    func stepStream(_ dt: CGFloat) {
        if self.flow > 0.03 {
            self.stream.append(WaterBit(x: self.kettleX - 1, y: self.kettleY - 1, vx: -26 - 12 * self.flow, vy: 30, w: lerp(1.2, 4.1, self.flow) * rnd(0.93, 1.07), z: self.aimZ, starts: !self.wasFlowing))
            self.wasFlowing = true
        } else {
            self.wasFlowing = false
        }
        self.landedAgo += dt
        for i in 0..<self.stream.count {
            self.stream[i].vy += 1150 * dt
            self.stream[i].x += self.stream[i].vx * dt
            self.stream[i].y += self.stream[i].vy * dt
            let bit: WaterBit = self.stream[i]
            if bit.y >= openY + self.waterDepth() + bit.z * 20 {
                self.land(bit, dt)
            }
        }
        let base: CGFloat = openY + self.waterDepth()
        self.stream.removeAll { $0.y >= base + $0.z * 20 }
    }

    func land(_ bit: WaterBit, _ dt: CGFloat) {
        let amount: CGFloat = bit.w / 4.1 * dt
        self.session.pour(Double(amount * 0.3))
        self.landedAgo = 0
        self.landX = clamp(bit.x / openRX, -0.8, 0.8)
        self.landZ = bit.z
        self.wet = min(1, self.wet + dt * 1.1)
        self.agitate = min(1, self.agitate + dt * 5)
        self.swirl += (self.landX * 0.5 + 0.22) * dt * 5
        if rnd(0, 1) < dt * 24 && self.foam.count < 80 {
            let a: CGFloat = rnd(0, tau)
            let d: CGFloat = rnd(0.05, 0.26)
            self.foam.append(Bubble(x: self.landX + cosine(a) * d, z: self.landZ + sine(a) * d, size: rnd(2, 8), tone: rnd(0, 1), life: rnd(5, 16), age: 0, r: 0))
        }
        if rnd(0, 1) < dt * 9 { self.phinRings.append(Ring(x: self.landX, z: self.landZ, age: 0)) }
        if rnd(0, 1) < dt * 20 {
            self.splashes.append(Droplet(x: bit.x, y: openY + self.waterDepth() + bit.z * 20, vx: rnd(-44, 44), vy: rnd(-95, -35), r: rnd(0.6, 1.5), age: 0))
        }
        if rnd(0, 1) < dt * 10 { self.cues.append(.bubble) }
    }

    func stepPhin(_ dt: CGFloat) {
        self.agitate = approach(self.agitate, 0, 1.6, dt)
        self.swirl = approach(self.swirl, 0, 0.55, dt)
        self.turned += self.swirl * dt * 0.6
        if self.wet > 0 { self.wet = min(1, self.wet + dt * 0.5) }
        for i in 0..<self.foam.count {
            self.foam[i].age += dt
            let f: Bubble = self.foam[i]
            self.foam[i].r = f.size * min(1, f.age * 2.4) * smooth(f.life, f.life - 0.6, f.age)
            let d: CGFloat = max(0.01, distance(f.x, f.z))
            let turn: CGFloat = self.swirl * dt * (1.1 - d * 0.55)
            let x: CGFloat = f.x * cosine(turn) - f.z * sine(turn)
            let z: CGFloat = f.x * sine(turn) + f.z * cosine(turn)
            let out: CGFloat = d < 0.84 ? self.agitate * dt * 0.35 + dt * 0.012 : 0
            self.foam[i].x = x + x / d * out
            self.foam[i].z = z + z / d * out
        }
        self.foam.removeAll { $0.age >= $0.life }
        for i in 0..<self.splashes.count {
            self.splashes[i].age += dt
            self.splashes[i].vy += 620 * dt
            self.splashes[i].x += self.splashes[i].vx * dt
            self.splashes[i].y += self.splashes[i].vy * dt
        }
        self.splashes.removeAll { $0.age >= 0.32 }
        for i in 0..<self.phinRings.count { self.phinRings[i].age += dt }
        self.phinRings.removeAll { $0.age >= 0.9 }
        if !self.praised && self.session.step == .fill && self.session.water >= 0.96 {
            self.praised = true
            self.praisedAt = self.clock
            self.cues.append(.reached)
        }
    }

    func stepLid(_ dt: CGFloat) {
        self.lidBounce = approach(self.lidBounce, 0, 9, dt)
        if self.session.step.rawValue < BrewStep.drip.rawValue || self.lidOn { return }
        self.lidTime += dt
        let t: CGFloat = clamp((self.lidTime - 0.05) / 0.75, 0, 1)
        let e: CGFloat = smooth(0, 1, t)
        self.lidDrop = 1 - e
        if t >= 1 {
            self.lidOn = true
            self.lidBounce = 1
            self.cues.append(.metal)
        }
    }

    func stepDrip(_ dt: CGFloat) {
        self.wobble = approach(self.wobble, 0, 2.6, dt)
        if self.session.step == .drip && self.lidOn {
            // Holding a finger down hurries it along.
            let holding: Bool = self.pressing && self.clock - self.pressedAt > 0.3
            let pace: CGFloat = holding || self.helping ? 3 : 1
            if self.tappedAt > 0 && self.clock - self.tappedAt > self.catchWindow {
                self.tappedAt = -9
                self.combo = 0
            }
            self.brewTime += dt * pace
            let progress: CGFloat = self.brewTime / self.dripSeconds
            while self.brewTime > self.nextDrop {
                self.drops.append(Droplet(x: 0, y: -glassH + 8, vx: 0, vy: 40, r: rnd(4, 5.2), age: 0))
                // Slow at first, then steady, then thinning out.
                var gap: CGFloat = 0.3
                if progress < 0.25 { gap = lerp(0.85, 0.3, progress / 0.25) }
                if progress > 0.7 { gap = lerp(0.3, 0.8, min(1, (progress - 0.7) / 0.3)) }
                self.nextDrop += gap * rnd(0.88, 1.12)
            }
        }
        let surface: CGFloat = self.liquidTop()
        for i in 0..<self.drops.count {
            self.drops[i].vy += 760 * dt
            self.drops[i].y += self.drops[i].vy * dt
            if self.drops[i].y >= surface { self.dropLanded(self.drops[i].x, surface) }
        }
        self.drops.removeAll { $0.y >= surface }
        for i in 0..<self.rings.count { self.rings[i].age += dt }
        self.rings.removeAll { $0.age >= 1.5 }
        for i in 0..<self.beads.count {
            self.beads[i].age += dt
            self.beads[i].vy += 520 * dt
            self.beads[i].x += self.beads[i].vx * dt
            self.beads[i].y += self.beads[i].vy * dt
        }
        self.beads.removeAll { $0.age >= 0.5 || $0.y >= surface + 4 }

        if self.session.step.rawValue >= BrewStep.add.rawValue && self.phinLift < 1 {
            if self.phinLift == 0 { self.cues.append(.metalSoft) }
            self.phinLift = min(1, self.phinLift + dt / 1.3)
        }
    }

    /// A tap in the drip: it belongs to the drop that just landed, or to the next one.
    func tapDrop() {
        guard self.session.step == .drip && self.lidOn else { return }
        if self.tappedAt > 0 { self.combo = 0 }
        if self.clock - self.landedAt <= self.catchWindow {
            self.landedAt = -9
            self.tappedAt = -9
            self.catchDrop()
        } else {
            self.tappedAt = self.clock
        }
    }

    func catchDrop() {
        self.combo += 1
        self.session.catchDrop(self.combo)
        self.rings.append(Ring(x: 0, z: 0, age: -0.2))
        for _ in 0..<9 {
            self.beads.append(Droplet(x: 0, y: self.liquidTop(), vx: rnd(-70, 70), vy: rnd(-170, -80), r: rnd(1, 2.4), age: 0))
        }
        self.cues.append(.caught)
    }

    func dropLanded(_ x: CGFloat, _ y: CGFloat) {
        self.session.drip(Double(1 / self.dropCount))
        self.wobble = 1
        self.rings.append(Ring(x: x, z: 0, age: 0))
        for _ in 0..<5 {
            self.beads.append(Droplet(x: x, y: y, vx: rnd(-34, 34), vy: rnd(-88, -34), r: rnd(0.6, 1.6), age: 0))
        }
        self.cues.append(.drop)
        if self.tappedAt > 0 && self.clock - self.tappedAt <= self.catchWindow {
            self.tappedAt = -9
            self.catchDrop()
        } else {
            self.landedAt = self.clock
        }
    }

    // MARK: Glass

    /// Total height of liquid, before it is squeezed to fit the glass.
    func rawHeight() -> CGFloat {
        var total: CGFloat = 24 * self.iceShare
        for layer in self.layers { total += layer.full * layer.amount }
        return total
    }

    /// Keeps even a very generous drink inside the glass.
    func squeeze() -> CGFloat {
        return min(1, self.brim / max(1, self.rawHeight()))
    }

    func liquidTop() -> CGFloat {
        return glassFloor - self.rawHeight() * self.squeeze()
    }

    /// How much whipped cream or similar lies on top, from 0 to 1. Stirring folds it in.
    func creamCover() -> CGFloat {
        var cover: CGFloat = 0
        for layer in self.layers {
            if layer.rank > 10 { cover = max(cover, layer.amount) }
        }
        return cover * (1 - self.mix)
    }

    /// Where the ice floats: in the coffee, below any cream.
    func iceTop() -> CGFloat {
        var cream: CGFloat = 0
        for layer in self.layers {
            if layer.rank > 10 { cream += layer.full * layer.amount }
        }
        return self.liquidTop() + (cream * self.squeeze() + 13 * self.creamCover()) * (1 - self.mix)
    }

    func stepGlass(_ dt: CGFloat) {
        // Coffee follows the drops.
        for i in 0..<self.layers.count {
            if self.layers[i].rank == 10 {
                self.layers[i].amount = approach(self.layers[i].amount, CGFloat(self.session.dripped), 3.2, dt)
            }
        }
        self.pourItems(dt)
        self.stepIce(dt)

        let stirring: Bool = self.session.step == .stir
        if stirring && self.helping { self.stirBy(380 * dt) }
        self.spoonIn = approach(self.spoonIn, stirring && self.stepTime > 0.2 ? 1 : 0, 5, dt)
        self.stirSpeed = approach(self.stirSpeed, 0, 2.2, dt)
        self.stirAngle += self.stirSpeed * dt
        self.mix = approach(self.mix, CGFloat(self.session.stirred), 3, dt)
        if self.sugar > 0 && self.session.stirred > 0 {
            self.sugar = min(self.sugar, 1 - CGFloat(self.session.stirred))
        }

        // Everything in the recipe is in the glass: go on.
        if self.session.step == .add && self.session.drink != nil {
            if self.queue.isEmpty && self.pouringItem == nil {
                self.settle += dt
                if self.settle > 0.5 { self.finishAdding(stir: self.wantsStir()) }
            }
        }
    }

    func wantsStir() -> Bool {
        guard let drink = self.session.drink else { return false }
        return drink.stirred
    }

    func finishAdding(stir: Bool) {
        self.session.finishAdding(stir: stir)
    }

    var busyPouring: Bool {
        return !self.queue.isEmpty || self.pouringItem != nil
    }

    func pourItems(_ dt: CGFloat) {
        self.pourFlow = 0
        if self.pouringItem == nil {
            if self.queue.isEmpty { return }
            self.pouringItem = self.queue.removeFirst()
            self.pourTime = 0
        }
        guard let item = self.pouringItem else { return }
        let before: CGFloat = self.pourTime
        self.pourTime += dt
        let t: CGFloat = self.pourTime
        if item == .ice {
            if before == 0 {
                let spots: [[CGFloat]] = [[-25, 31, 0.3], [22, 33, -0.4], [-3, 30, 0.9], [34, 27, 0.1], [-32, 28, -0.7]]
                for i in 0..<spots.count {
                    self.ice.append(IceCube(x: spots[i][0], y: -glassH - 130, vy: 0, size: spots[i][1], angle: spots[i][2], depth: i < 2 ? 4 : (i == 2 ? -9 : 24), delay: CGFloat(i) * 0.13, landed: false))
                }
            }
            if t > 1.3 { self.pouringItem = nil }
            return
        }
        if item == .iceCream {
            let goal: CGFloat = self.liquidTop() - 12
            if before == 0 { self.iceCreamY = -glassH - 130 }
            self.iceCream = min(1, self.iceCream + dt * 5)
            self.iceCreamY = min(goal, self.iceCreamY + dt * (120 + t * 620))
            if t > 1.1 {
                self.pouringItem = nil
                self.wobble = 1
                self.rings.append(Ring(x: 0, z: 0, age: 0))
                self.cues.append(.plop)
            }
            return
        }
        // Liquids and sugar: a stream for a moment, then it stops.
        self.pourFlow = smooth(0.25, 0.45, t) * smooth(1.35, 1.2, t)
        let share: CGFloat = clamp((t - 0.4) / 0.9, 0, 1)
        if item == .sugar {
            self.sugar = max(self.sugar, share)
        } else if let layer = layerFor(item) {
            var found: Bool = false
            for i in 0..<self.layers.count {
                if self.layers[i].rank == layer.rank {
                    self.layers[i].amount = max(self.layers[i].amount, share)
                    found = true
                }
            }
            if !found {
                self.layers.append(layer)
                self.layers.sort { $0.rank < $1.rank }
            }
        }
        if self.pourFlow > 0.3 { self.wobble = max(self.wobble, 0.5) }
        if t > 1.7 {
            self.pouringItem = nil
            self.cues.append(.plop)
        }
    }

    func stepIce(_ dt: CGFloat) {
        var landed: CGFloat = 0
        let top: CGFloat = self.iceTop()
        for i in 0..<self.ice.count {
            if self.ice[i].delay > 0 {
                self.ice[i].delay -= dt
                continue
            }
            let goal: CGFloat = top + self.ice[i].depth
            if self.ice[i].landed {
                landed += 1
                let bob: CGFloat = sine(self.clock * 1.3 + self.ice[i].x) * 1.2 + self.wobble * 2
                self.ice[i].y = approach(self.ice[i].y, goal + bob, 7, dt)
                self.ice[i].angle += self.stirSpeed * dt * 0.12
            } else {
                self.ice[i].vy += 900 * dt
                self.ice[i].y += self.ice[i].vy * dt
                if self.ice[i].y >= goal {
                    self.ice[i].y = goal + 8
                    self.ice[i].landed = true
                    self.wobble = 1
                    self.rings.append(Ring(x: self.ice[i].x, z: 0, age: 0))
                    self.cues.append(.ice)
                }
            }
        }
        self.iceShare = approach(self.iceShare, landed / 5, 6, dt)
        if self.pouringItem != .iceCream && self.iceCream > 0 {
            self.iceCreamY = approach(self.iceCreamY, self.liquidTop() - 12, 6, dt)
        }
    }

    // MARK: Steam and camera

    func stepSteam(_ dt: CGFloat) {
        var rate: CGFloat = 0
        var y: CGFloat = openY + 6
        var wide: CGFloat = 46
        let now: BrewStep = self.session.step
        if now == .bloom || now == .fill { rate = self.wet * 13 + self.flow * 6 }
        if self.lidOn && now == .drip {
            rate = 4
            y = openY - 6
            wide = 72
        }
        if now.rawValue >= BrewStep.add.rawValue && self.ice.isEmpty && self.iceCream == 0 {
            rate = 7
            y = self.liquidTop() - 6
            wide = 36
        }
        if self.calm { rate *= 0.4 }
        self.steamDebt += rate * dt
        while self.steamDebt > 1 {
            self.steamDebt -= 1
            self.steam.append(Puff(x: rnd(-wide, wide) * 0.8, y: y + rnd(-6, 8), age: 0, life: rnd(2.2, 4.2), r: rnd(9, 17), seed: rnd(0, 100), up: rnd(24, 44), strength: rnd(0.35, 0.8)))
        }
        for i in 0..<self.steam.count {
            self.steam[i].age += dt
            self.steam[i].y -= self.steam[i].up * dt
            let sway: CGFloat = sine(self.steam[i].age * 1.9 + self.steam[i].seed) * 11
            let drift: CGFloat = sine(self.steam[i].y * 0.03 + self.clock * 0.7) * 9
            self.steam[i].x += (sway + drift + 3) * dt
        }
        self.steam.removeAll { $0.age >= $0.life }
    }

    /// The drawing for the step. With Reduce Motion the glass does not travel between
    /// its places, so each place is a drawing of its own.
    func sceneNow() -> Act {
        switch self.session.step {
        case .scoop: return .scoop
        case .bloom, .fill: return .pour
        case .drip: return .drip
        case .add: return .add
        case .stir: return self.calm ? .stir : .add
        case .served: return self.calm ? .served : .add
        }
    }

    func stepScene(_ dt: CGFloat) {
        self.sceneTime += dt
        let now: Act = self.sceneNow()
        if now != self.scene {
            self.oldScene = self.scene
            self.scene = now
            self.sceneTime = 0
            self.steam = []
        }
        let step: BrewStep = self.session.step
        self.toStir = approach(self.toStir, step == .stir ? 1 : 0, 4, dt)
        self.toServed = approach(self.toServed, step == .served ? 1 : 0, 4, dt)
    }

    func stepCamera(_ dt: CGFloat) {
        var z: CGFloat = 1
        var y: CGFloat = -190
        let now: BrewStep = self.session.step
        if now == .drip && self.lidOn {
            z = 1.2
            y = -90
        }
        if now == .add || now == .stir {
            z = 1.06
            y = -60
        }
        if now == .served {
            z = 1.2
            y = -40
        }
        if self.calm { z = 1 }
        self.zoom = approach(self.zoom, z, 1.4, dt)
        self.focusY = approach(self.focusY, y, 1.4, dt)
    }
}
