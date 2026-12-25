/// Something that can go into the glass after the coffee has dripped.
public enum Ingredient: String, CaseIterable, Codable, Sendable {
    case condensedMilk
    case sugar
    case ice
    case freshMilk
    case saltedCream
    case eggCream
    case coconutCream
    case yogurt
    case avocado
    case iceCream

    public var name: String {
        switch self {
        case .condensedMilk: return "Condensed milk"
        case .sugar: return "Sugar"
        case .ice: return "Ice"
        case .freshMilk: return "Fresh milk"
        case .saltedCream: return "Salted cream"
        case .eggCream: return "Egg cream"
        case .coconutCream: return "Coconut cream"
        case .yogurt: return "Yogurt"
        case .avocado: return "Avocado"
        case .iceCream: return "Ice cream"
        }
    }
}
