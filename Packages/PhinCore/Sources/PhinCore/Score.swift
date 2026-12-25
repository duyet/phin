/// A friendly score for a finished cup. There is no way to fail: the lowest score is one star.
public struct Score: Equatable, Sendable {
    public enum Part: String, CaseIterable, Sendable {
        case grounds
        case bloom
        case water
        case recipe
    }

    public let grounds: Double
    public let bloom: Double
    public let water: Double
    public let recipe: Double
    public let fullAroma: Bool

    public init(_ session: BrewSession) {
        grounds = Score.closeness(session.grounds, to: session.groundsGoal, free: 0.07, zero: 0.35)

        if session.bloomed {
            bloom = Score.closeness(session.bloomWater, to: BrewSession.bloomGoal, free: 0.12, zero: 0.6)
        } else {
            bloom = 0.2
        }

        let level = Score.closeness(session.water, to: 1, free: 0.07, zero: 0.35)
        water = session.spill > 0 ? min(level, 0.2) : level

        fullAroma = session.fullAroma

        let wrong = session.added.filter { !session.belongs($0) }.count
        let missing = session.missing.count
        recipe = max(0, 1 - 0.4 * Double(wrong + missing))
    }

    /// 0 to 1.
    public var total: Double {
        0.25 * grounds + 0.15 * bloom + 0.25 * water + 0.35 * recipe
    }

    public var stars: Int {
        if total >= 0.85 { return 3 }
        if total >= 0.6 { return 2 }
        return 1
    }

    /// The rare gold seal: a cup made almost perfectly, with its full aroma.
    public var isSealed: Bool {
        return total >= 0.97 && fullAroma
    }

    /// The part with the most room to improve, or `nil` when the cup was near perfect.
    public var weakest: Part? {
        let parts: [(Part, Double)] = [(.grounds, grounds), (.bloom, bloom), (.water, water), (.recipe, recipe)]
        guard let worst = parts.min(by: { $0.1 < $1.1 }), worst.1 < 0.85 else { return nil }
        return worst.0
    }

    /// 1 within `free` of the goal, falling to 0 at `zero`.
    static func closeness(_ value: Double, to goal: Double, free: Double, zero: Double) -> Double {
        let miss = abs(value - goal)
        if miss <= free { return 1 }
        return max(0, 1 - (miss - free) / (zero - free))
    }
}
