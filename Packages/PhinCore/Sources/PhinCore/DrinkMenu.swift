/// One drink on the menu.
public struct Drink: Identifiable, Equatable, Sendable {
    /// Stable key used in saved progress. Never change it after release.
    public let id: String
    public let name: String
    public let english: String
    /// How full the phin should be with ground coffee, from 0 to 1.
    public let grounds: Double
    public let ingredients: [Ingredient]
    /// Layered drinks are served without stirring.
    public let stirred: Bool
    public let note: String

    public var isIced: Bool {
        return ingredients.contains(.ice) || ingredients.contains(.iceCream)
    }
}

public enum DrinkMenu {
    /// The drinks, in the order they unlock.
    public static let drinks: [Drink] = [
        Drink(
            id: "sua-da",
            name: "Cà phê sữa đá",
            english: "Iced coffee with condensed milk",
            grounds: 0.7,
            ingredients: [.condensedMilk, .ice],
            stirred: true,
            note: "The everyday classic: dark, sweet and very cold."
        ),
        Drink(
            id: "den-da",
            name: "Cà phê đen đá",
            english: "Iced black coffee",
            grounds: 0.8,
            ingredients: [.sugar, .ice],
            stirred: true,
            note: "Strong and simple, with a little sugar and a lot of ice."
        ),
        Drink(
            id: "bac-xiu",
            name: "Bạc xỉu",
            english: "Milky iced coffee",
            grounds: 0.5,
            ingredients: [.condensedMilk, .freshMilk, .ice],
            stirred: true,
            note: "More milk than coffee. A Saigon favourite for slow mornings."
        ),
        Drink(
            id: "trung",
            name: "Cà phê trứng",
            english: "Egg coffee",
            grounds: 0.7,
            ingredients: [.eggCream],
            stirred: false,
            note: "Whipped egg yolk and sugar on hot coffee, a Hanoi invention."
        ),
        Drink(
            id: "muoi",
            name: "Cà phê muối",
            english: "Salt coffee",
            grounds: 0.7,
            ingredients: [.condensedMilk, .ice, .saltedCream],
            stirred: false,
            note: "From Huế. A pinch of salt in the cream makes the coffee taste sweeter."
        ),
        Drink(
            id: "cot-dua",
            name: "Cà phê cốt dừa",
            english: "Coconut coffee",
            grounds: 0.7,
            ingredients: [.condensedMilk, .ice, .coconutCream],
            stirred: false,
            note: "Icy coconut cream over dark coffee."
        ),
        Drink(
            id: "sua-nong",
            name: "Cà phê sữa nóng",
            english: "Hot coffee with condensed milk",
            grounds: 0.7,
            ingredients: [.condensedMilk],
            stirred: true,
            note: "The same sweet coffee, for a cool northern morning."
        ),
        Drink(
            id: "den-nong",
            name: "Cà phê đen nóng",
            english: "Hot black coffee",
            grounds: 0.8,
            ingredients: [.sugar],
            stirred: true,
            note: "Small, hot and strong. Sip it slowly."
        ),
        Drink(
            id: "sua-tuoi",
            name: "Cà phê sữa tươi",
            english: "Iced coffee with fresh milk",
            grounds: 0.6,
            ingredients: [.sugar, .freshMilk, .ice],
            stirred: true,
            note: "Lighter than condensed milk, and softer on the tongue."
        ),
        Drink(
            id: "sua-chua",
            name: "Sữa chua cà phê",
            english: "Yogurt coffee",
            grounds: 0.6,
            ingredients: [.condensedMilk, .yogurt, .ice],
            stirred: true,
            note: "Cold, tangy yogurt with a spoonful of strong coffee."
        ),
        Drink(
            id: "bo",
            name: "Cà phê bơ",
            english: "Avocado coffee",
            grounds: 0.7,
            ingredients: [.condensedMilk, .avocado, .ice],
            stirred: false,
            note: "Creamy blended avocado under dark coffee. Dessert in a glass."
        ),
        Drink(
            id: "kem",
            name: "Cà phê kem",
            english: "Coffee with ice cream",
            grounds: 0.8,
            ingredients: [.condensedMilk, .iceCream],
            stirred: false,
            note: "Strong coffee and a scoop of vanilla that melts as you talk."
        ),
    ]

    public static func drink(id: String) -> Drink? {
        return drinks.first { $0.id == id }
    }

    /// The jars on the table for an order. Orders that are scored also get a few that do not belong.
    public static func tray(for drink: Drink?, withExtras: Bool) -> [Ingredient] {
        guard let drink = drink else { return Ingredient.allCases }
        if !withExtras { return drink.ingredients }
        let extras: [Ingredient] = [.condensedMilk, .ice, .sugar, .freshMilk, .coconutCream]
        var chosen: [Ingredient] = drink.ingredients
        for extra in extras where chosen.count < 5 && !chosen.contains(extra) {
            chosen.append(extra)
        }
        return Ingredient.allCases.filter { chosen.contains($0) }
    }
}
