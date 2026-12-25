import Foundation

public enum Language: String, CaseIterable, Sendable {
    case english = "en"
    case vietnamese = "vi"

    /// The name of the language in that language.
    public var name: String {
        switch self {
        case .english: return "English"
        case .vietnamese: return "Tiếng Việt"
        }
    }

    /// The first language on the phone's list that the game speaks.
    public static func preferred(from list: [String]) -> Language {
        for tag in list {
            if let language = Language(rawValue: String(tag.prefix { $0 != "-" && $0 != "_" })) { return language }
        }
        return .english
    }
}

/// Says things in one language. English text is the key: `say("Make %1", drink.name)`.
/// Write the text right there in the call, because a test looks for it in the source.
public struct Words: Equatable, Sendable {
    public let language: Language

    public init(_ language: Language) {
        self.language = language
    }

    public var locale: Locale { Locale(identifier: language.rawValue) }

    public func callAsFunction(_ english: String, _ values: String...) -> String {
        var text = english
        if language == .vietnamese { text = Self.vietnamese[english] ?? english }
        for (index, value) in values.enumerated() {
            text = text.replacingOccurrences(of: "%\(index + 1)", with: value)
        }
        return text
    }
}
