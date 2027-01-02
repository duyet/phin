/// How a regular likes their coffee. A taste changes the recipe of one order.
public enum Taste: String, CaseIterable, Sendable {
    case strong
    case light
    case noIce
    case extraMilk

    /// The same drink made to this taste, or `nil` when it would change nothing or spoil the drink.
    public func order(_ drink: Drink) -> Drink? {
        switch self {
        case .strong:
            guard drink.grounds <= 0.75 else { return nil }
            return drink.with(grounds: drink.grounds + 0.15, ingredients: drink.ingredients)
        case .light:
            guard drink.grounds >= 0.6 else { return nil }
            return drink.with(grounds: drink.grounds - 0.15, ingredients: drink.ingredients)
        case .noIce:
            guard drink.ingredients.contains(.ice), drink.ingredients.count > 1 else { return nil }
            return drink.with(grounds: drink.grounds, ingredients: drink.ingredients.filter { $0 != .ice })
        case .extraMilk:
            guard drink.stirred, !drink.ingredients.contains(.freshMilk) else { return nil }
            return drink.with(grounds: drink.grounds, ingredients: drink.ingredients + [.freshMilk])
        }
    }
}

extension Drink {
    func with(grounds: Double, ingredients: [Ingredient]) -> Drink {
        Drink(id: id, name: name, english: english, grounds: grounds, ingredients: ingredients, stirred: stirred, note: note)
    }
}

/// Someone who comes back, always with the same taste, and tells a little more each time.
public struct Regular: Identifiable, Equatable, Sendable {
    /// Stable key used in saved progress. Never change it after release.
    public let id: String
    public let name: String
    public let taste: Taste
    public let asks: String
    public let stories: [String]

    public static let all: [Regular] = [
        Regular(
            id: "tu", name: "Bác Tư", taste: .strong, asks: "Extra strong, please.",
            stories: [
                "“I have pedalled a cyclo on this street for thirty years.”",
                "“My first customer was a bride. She was late, so we flew.”",
                "“She came back today, with her granddaughter.”",
                "“I could stop working. But who would I drink coffee with?”",
            ]
        ),
        Regular(
            id: "lan", name: "Cô Lan", taste: .noIce, asks: "No ice for me.",
            stories: [
                "“The flower market opens at two in the morning. I need this.”",
                "“Lotus today. They close by noon, so sell fast or smile.”",
                "“Someone buys one white rose every Friday and never says why.”",
                "“It was for his mother. Today he bought two, one for me.”",
            ]
        ),
        Regular(
            id: "minh", name: "Minh", taste: .light, asks: "Not too strong. I have an exam.",
            stories: [
                "“If I sleep now, I will forget everything I read.”",
                "“I passed! Barely. Please do not tell my mum about barely.”",
                "“I have started drawing the people who come here.”",
                "“They want to print my drawings. You are on page one.”",
            ]
        ),
        Regular(
            id: "sau", name: "Bà Sáu", taste: .extraMilk, asks: "With fresh milk too, dear.",
            stories: [
                "“My husband made coffee just like this. Do not hurry it.”",
                "“That phin is dented. Good. A dent means it was used.”",
                "“I taught the whole street to cook. Nobody measures any more.”",
                "“Keep my cup by the window. I will be back tomorrow.”",
            ]
        ),
    ]
}

/// A regular at the door, and the drink made the way they like it.
public struct Visit: Equatable, Sendable {
    public let regular: Regular
    public let drink: Drink
}

/// The drink that one day asks for.
public struct DayCup: Codable, Equatable, Sendable {
    let day: Int
    let drink: String
}

extension PlayerProgress {
    /// Who is waiting. They come once the player knows two drinks, one after another, and stay until served.
    public var visitor: Visit? {
        let known = DrinkMenu.drinks.filter { hasServed($0) }
        guard known.count >= 2 else { return nil }
        let total = visits.values.reduce(0, +)
        for turn in 0..<Regular.all.count {
            let regular = Regular.all[(total + turn) % Regular.all.count]
            let orders = known.compactMap { regular.taste.order($0) }
            if !orders.isEmpty { return Visit(regular: regular, drink: orders[total % orders.count]) }
        }
        return nil
    }

    /// Serves the regular and returns what they tell this time. After the last story they start again.
    public mutating func welcome(_ regular: Regular) -> String {
        let count = visits[regular.id] ?? 0
        visits[regular.id] = count + 1
        return regular.stories[count % regular.stories.count]
    }

    /// The cup of the day, from the drinks that are open. `day` counts whole days on the player's calendar.
    public func cupOfTheDay(_ day: Int) -> Drink? {
        guard cups > 0 else { return nil }
        if let dayCup, dayCup.day == day, let drink = DrinkMenu.drink(id: dayCup.drink) { return drink }
        let open = DrinkMenu.drinks.filter { isUnlocked($0) }
        // Seven shares no factor with twelve, so neighbouring days differ.
        return open[(abs(day) * 7) % open.count]
    }

    /// Holds on to the cup of this day, whatever opens later. Call it when the day starts and after a cup.
    /// A save from before 0.1.4 has none, and keeps the cup that it showed last.
    public mutating func keepCup(of day: Int) {
        guard dayCup?.day != day, let drink = cupOfTheDay(day) else { return }
        dayCup = DayCup(day: day, drink: drink.id)
    }

    /// Stamps the day if this was its cup. Returns `false` when it was not, or the day is stamped already.
    public mutating func stamp(_ day: Int, for drink: Drink) -> Bool {
        guard !days.contains(day), cupOfTheDay(day)?.id == drink.id else { return false }
        days.insert(day)
        return true
    }
}
