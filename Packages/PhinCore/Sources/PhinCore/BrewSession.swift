/// The steps of one cup, in order.
public enum BrewStep: Int, Sendable {
    case scoop
    case bloom
    case fill
    case drip
    case add
    case stir
    case served
}

/// The rules for making one cup. It knows nothing about drawing, sound or touch.
public struct BrewSession: Sendable {
    /// `nil` when the player is making a drink of their own.
    public let drink: Drink?

    public internal(set) var step: BrewStep = .scoop
    /// Ground coffee in the phin. 1 is level with the inner rim.
    public internal(set) var grounds: Double = 0
    /// Hot water in the phin. 1 is exactly at the fill line.
    public internal(set) var water: Double = 0
    /// How much water ran over the side.
    public internal(set) var spill: Double = 0
    /// Water in the phin when the player paused for the bloom.
    public internal(set) var bloomWater: Double = 0
    /// Seconds since the player last poured, during the bloom.
    public internal(set) var rest: Double = 0
    public internal(set) var bloomed: Bool = false
    /// How much of the coffee has dripped through, from 0 to 1.
    public internal(set) var dripped: Double = 0
    /// The most drops caught in a row by tapping just as they landed.
    public internal(set) var bestRun: Int = 0
    public internal(set) var added: [Ingredient] = []
    public internal(set) var stirred: Double = 0

    public static let maxGrounds: Double = 1
    public static let minGrounds: Double = 0.3
    public static let maxWater: Double = 1.3
    public static let minWater: Double = 0.7
    public static let bloomGoal: Double = 0.25
    public static let bloomMinimum: Double = 0.1
    public static let bloomSeconds: Double = 1.6
    /// Drops in a row that give the cup its full aroma. A run, because fast tapping hits every drop but never two in a row.
    public static let aromaGoal: Int = 8

    public init(drink: Drink?) {
        self.drink = drink
    }

    public var groundsGoal: Double {
        guard let drink = drink else { return 0.7 }
        return drink.grounds
    }

    // MARK: Ground coffee

    public mutating func addGrounds(_ amount: Double) {
        guard self.step == .scoop else { return }
        self.grounds = min(BrewSession.maxGrounds, self.grounds + max(0, amount))
    }

    /// Moves on when there is enough coffee to brew. Returns false when it needs more.
    @discardableResult
    public mutating func finishGrounds() -> Bool {
        guard self.step == .scoop else { return false }
        guard self.grounds >= max(BrewSession.minGrounds, self.groundsGoal - 0.15) else { return false }
        self.step = .bloom
        return true
    }

    // MARK: Water

    public mutating func pour(_ amount: Double) {
        guard self.step == .bloom || self.step == .fill else { return }
        self.rest = 0
        let level: Double = self.water + max(0, amount)
        self.water = min(BrewSession.maxWater, level)
        self.spill = min(1, self.spill + max(0, level - BrewSession.maxWater) * 2)
        if self.step == .bloom && self.water >= BrewSession.minWater {
            // Poured straight through without a pause.
            self.bloomWater = self.water
            self.step = .fill
        }
    }

    /// Time passing without water. The first pause after wetting the coffee is the bloom.
    public mutating func wait(_ seconds: Double) {
        guard self.step == .bloom && self.water >= BrewSession.bloomMinimum else { return }
        self.rest += max(0, seconds)
        if self.rest >= BrewSession.bloomSeconds {
            self.bloomWater = self.water
            self.bloomed = true
            self.step = .fill
        }
    }

    public var canPlaceLid: Bool {
        return self.step == .fill && self.water >= BrewSession.minWater
    }

    @discardableResult
    public mutating func placeLid() -> Bool {
        guard self.canPlaceLid else { return false }
        self.step = .drip
        return true
    }

    // MARK: Drip

    public var fullAroma: Bool {
        return self.bestRun >= BrewSession.aromaGoal
    }

    /// A tap in time with a drop, the `run`th in a row. It only ever adds, so nobody has to do it.
    public mutating func catchDrop(_ run: Int) {
        guard self.step == .drip || self.step == .add else { return }
        self.bestRun = max(self.bestRun, run)
    }

    /// `amount` is the share of the coffee that came through.
    public mutating func drip(_ amount: Double) {
        guard self.step == .drip else { return }
        self.dripped = min(1, self.dripped + max(0, amount))
        if self.dripped >= 0.999 {
            self.dripped = 1
            self.step = .add
        }
    }

    // MARK: Finishing the drink

    /// Each ingredient goes in once. Returns false when it is already in the glass.
    @discardableResult
    public mutating func add(_ ingredient: Ingredient) -> Bool {
        guard self.step == .add && !self.added.contains(ingredient) else { return false }
        self.added.append(ingredient)
        return true
    }

    public var missing: [Ingredient] {
        guard let drink = drink else { return [] }
        return drink.ingredients.filter { !self.added.contains($0) }
    }

    public func belongs(_ ingredient: Ingredient) -> Bool {
        guard let drink = drink else { return true }
        return drink.ingredients.contains(ingredient)
    }

    /// Moves on once everything in the recipe is in. A drink of your own can go on at any time.
    @discardableResult
    public mutating func finishAdding(stir: Bool) -> Bool {
        guard self.step == .add && self.missing.isEmpty else { return false }
        self.step = stir ? .stir : .served
        return true
    }

    public mutating func stir(_ amount: Double) {
        guard self.step == .stir else { return }
        self.stirred = min(1, self.stirred + max(0, amount))
        if self.stirred >= 0.999 {
            self.stirred = 1
            self.step = .served
        }
    }
}
