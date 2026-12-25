import Foundation

/// What the player has done so far. Saved on the device only.
public struct PlayerProgress: Codable, Equatable, Sendable {
    /// Best star count by drink id. A drink served in relaxed mode is stored with 0 stars.
    public private(set) var stars: [String: Int]
    public private(set) var cups: Int
    /// Ids of drinks that have earned the gold seal.
    public private(set) var seals: Set<String>
    /// How often each regular has been served, by id.
    public internal(set) var visits: [String: Int]
    /// The days whose cup was made. There is no streak: a missed day costs nothing.
    public internal(set) var days: Set<Int>

    public init() {
        stars = [:]
        cups = 0
        seals = []
        visits = [:]
        days = []
    }

    private enum CodingKeys: String, CodingKey {
        case stars
        case cups
        case seals
        case visits
        case days
    }

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        stars = try values.decodeIfPresent([String: Int].self, forKey: .stars) ?? [:]
        cups = try values.decodeIfPresent(Int.self, forKey: .cups) ?? 0
        seals = try values.decodeIfPresent(Set<String>.self, forKey: .seals) ?? []
        visits = try values.decodeIfPresent([String: Int].self, forKey: .visits) ?? [:]
        days = try values.decodeIfPresent(Set<Int>.self, forKey: .days) ?? []
    }

    public func hasServed(_ drink: Drink) -> Bool {
        stars[drink.id] != nil
    }

    public func bestStars(for drink: Drink) -> Int {
        stars[drink.id] ?? 0
    }

    /// The first drink is always open. Serving a drink, in any mode, opens the next one.
    public func isUnlocked(_ drink: Drink) -> Bool {
        // By id, because an order made to a regular's taste is still the same drink.
        guard let index = DrinkMenu.drinks.firstIndex(where: { $0.id == drink.id }) else { return false }
        if index == 0 || hasServed(drink) { return true }
        return hasServed(DrinkMenu.drinks[index - 1])
    }

    public var unlockedCount: Int {
        DrinkMenu.drinks.filter { isUnlocked($0) }.count
    }

    public var totalStars: Int {
        DrinkMenu.drinks.reduce(0) { $0 + bestStars(for: $1) }
    }

    public func hasSeal(_ drink: Drink) -> Bool {
        seals.contains(drink.id)
    }

    /// Every drink served with three stars.
    public var isComplete: Bool {
        totalStars == DrinkMenu.drinks.count * 3
    }

    /// The next order: the first drink not served yet, then the one with the fewest stars.
    public var nextDrink: Drink {
        if let fresh = DrinkMenu.drinks.first(where: { !hasServed($0) }) { return fresh }
        return DrinkMenu.drinks.min { bestStars(for: $0) < bestStars(for: $1) } ?? DrinkMenu.drinks[0]
    }

    /// Records a finished cup. Pass `nil` stars for relaxed mode and `nil` drink for your own recipe.
    /// Returns the drink that this cup unlocked, if any.
    @discardableResult
    public mutating func record(_ drink: Drink?, stars earned: Int?, sealed: Bool = false) -> Drink? {
        cups += 1
        guard let drink = drink, let index = DrinkMenu.drinks.firstIndex(where: { $0.id == drink.id }) else { return nil }
        if sealed { seals.insert(drink.id) }
        let next: Drink? = index + 1 < DrinkMenu.drinks.count ? DrinkMenu.drinks[index + 1] : nil
        let wasOpen = next.map { isUnlocked($0) } ?? true
        stars[drink.id] = max(bestStars(for: drink), min(3, max(0, earned ?? 0)))
        return wasOpen ? nil : next
    }

    // MARK: Saving

    public func encoded() -> Data? {
        try? JSONEncoder().encode(self)
    }

    /// Damaged or missing data gives fresh progress instead of a crash.
    public init(saved data: Data?) {
        guard let data = data, let progress = try? JSONDecoder().decode(PlayerProgress.self, from: data) else {
            self.init()
            return
        }
        self = progress
    }
}
