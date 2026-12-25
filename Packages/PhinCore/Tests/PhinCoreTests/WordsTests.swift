import Foundation
import XCTest
@testable import PhinCore

final class WordsTests: XCTestCase {
    func testPhoneLanguage() {
        XCTAssertEqual(Language.preferred(from: ["vi-VN", "en-US"]), .vietnamese)
        XCTAssertEqual(Language.preferred(from: ["fr-FR", "vi", "en"]), .vietnamese)
        XCTAssertEqual(Language.preferred(from: ["en-GB", "vi-VN"]), .english)
        XCTAssertEqual(Language.preferred(from: ["ja-JP"]), .english)
    }

    func testValuesGoIntoTheText() {
        XCTAssertEqual(Words(.english)("Order: %1, with %2", "Bạc xỉu", "ice"), "Order: Bạc xỉu, with ice")
        XCTAssertEqual(Words(.vietnamese)("%1 in a row", "5"), "5 giọt liên tiếp")
    }

    /// Everything the game says has a Vietnamese version, and nothing is left over.
    func testVietnameseIsComplete() throws {
        var said = Set(Ingredient.allCases.map(\.name))
        said.formUnion(DrinkMenu.drinks.flatMap { [$0.english, $0.note] })
        said.formUnion(Regular.all.flatMap { [$0.asks] + $0.stories })
        for (_, text) in try appSources() { said.formUnion(matches(#"\bsay\("((?:[^"\\]|\\.)*)""#, in: text)) }
        XCTAssertGreaterThan(said.count, 120)

        let known = Set(Words.vietnamese.keys)
        XCTAssertEqual(said.subtracting(known).sorted(), [], "No Vietnamese for these")
        XCTAssertEqual(known.subtracting(said).sorted(), [], "The game no longer says these")
        for (english, vietnamese) in Words.vietnamese {
            XCTAssertEqual(Set(matches(#"(%\d)"#, in: english)), Set(matches(#"(%\d)"#, in: vietnamese)), english)
            // The font has whole letters, not loose accents.
            XCTAssertEqual(Array(vietnamese.unicodeScalars), Array(vietnamese.precomposedStringWithCanonicalMapping.unicodeScalars), english)
        }
    }

    /// Text that goes straight to the screen would stay English.
    func testNoTextSkipsTheTranslation() throws {
        let direct = #"\b(?:Text|Button|Toggle|Label|value|link|note|navigationTitle|confirmationDialog|accessibilityLabel|accessibilityValue|accessibilityHint)\("([^"\\]*[A-Za-z][^"\\]*)""#
        for (file, text) in try appSources() {
            XCTAssertEqual(matches(direct, in: text).filter { $0 != "Phin" }, [], file)
        }
    }

    private func appSources() throws -> [(String, String)] {
        var root = URL(fileURLWithPath: #filePath)
        for _ in 0..<5 { root.deleteLastPathComponent() }
        let files = try ["UI", "Game"].flatMap {
            try FileManager.default.contentsOfDirectory(at: root.appendingPathComponent("App/Sources/\($0)"), includingPropertiesForKeys: nil)
        }
        return try files.filter { $0.pathExtension == "swift" }.map { ($0.lastPathComponent, try String(contentsOf: $0, encoding: .utf8)) }
    }

    private func matches(_ pattern: String, in text: String) -> [String] {
        let regex = try! NSRegularExpression(pattern: pattern)
        return regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap {
            Range($0.range(at: 1), in: text).map { String(text[$0]) }
        }
    }
}
