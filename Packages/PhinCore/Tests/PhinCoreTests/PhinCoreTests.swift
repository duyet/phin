import Foundation
import XCTest
@testable import PhinCore

final class MenuTests: XCTestCase {
    func testMenuIsWellFormed() {
        XCTAssertEqual(DrinkMenu.drinks.count, 12)
        XCTAssertEqual(Set(DrinkMenu.drinks.map(\.id)).count, 12)
        for drink in DrinkMenu.drinks {
            XCTAssertFalse(drink.ingredients.isEmpty, drink.id)
            XCTAssertEqual(Set(drink.ingredients).count, drink.ingredients.count, drink.id)
            XCTAssertTrue((0.4...0.9).contains(drink.grounds), drink.id)
            XCTAssertEqual(drink.name, drink.name.precomposedStringWithCanonicalMapping, drink.id)
        }
        XCTAssertEqual(Set(DrinkMenu.drinks.flatMap(\.ingredients)), Set(Ingredient.allCases))
    }

    func testTrayHoldsTheRecipe() {
        for drink in DrinkMenu.drinks {
            let tray = DrinkMenu.tray(for: drink, withExtras: true)
            XCTAssertEqual(tray.count, 5, drink.id)
            XCTAssertTrue(Set(tray).isSuperset(of: drink.ingredients), drink.id)
            XCTAssertEqual(DrinkMenu.tray(for: drink, withExtras: false), drink.ingredients)
        }
        XCTAssertEqual(DrinkMenu.tray(for: nil, withExtras: true), Ingredient.allCases)
    }
}

final class BrewSessionTests: XCTestCase {
    /// Brews a cup up to the point where things go into the glass.
    private func brewed(_ drink: Drink?, grounds: Double? = nil, bloom: Double = 0.25, water: Double = 1) -> BrewSession {
        var session = BrewSession(drink: drink)
        session.addGrounds(grounds ?? session.groundsGoal)
        XCTAssertTrue(session.finishGrounds())
        session.pour(bloom)
        session.wait(BrewSession.bloomSeconds)
        session.pour(water - bloom)
        XCTAssertTrue(session.placeLid())
        session.drip(1)
        XCTAssertEqual(session.step, .add)
        return session
    }

    func testAPerfectCupOfEveryDrinkGetsThreeStars() {
        for drink in DrinkMenu.drinks {
            var session = brewed(drink)
            for ingredient in drink.ingredients { XCTAssertTrue(session.add(ingredient)) }
            XCTAssertTrue(session.finishAdding(stir: drink.stirred))
            if drink.stirred {
                XCTAssertEqual(session.step, .stir)
                session.stir(1)
            }
            XCTAssertEqual(session.step, .served)
            let score = Score(session)
            XCTAssertEqual(score.total, 1, accuracy: 0.0001, drink.id)
            XCTAssertEqual(score.stars, 3)
            XCTAssertNil(score.weakest)
        }
    }

    func testStepsCannotBeSkipped() {
        var session = BrewSession(drink: DrinkMenu.drinks[0])
        session.pour(1)
        XCTAssertEqual(session.water, 0)
        XCTAssertFalse(session.finishGrounds())
        XCTAssertFalse(session.placeLid())
        XCTAssertFalse(session.add(.ice))
        session.addGrounds(0.7)
        session.finishGrounds()
        session.pour(0.2)
        XCTAssertFalse(session.canPlaceLid)
        XCTAssertEqual(session.step, .bloom)
    }

    func testBloomNeedsAnUnbrokenPause() {
        var session = BrewSession(drink: nil)
        session.addGrounds(0.7)
        session.finishGrounds()
        session.wait(10)
        XCTAssertEqual(session.step, .bloom, "Dry coffee does not bloom")
        session.pour(0.2)
        session.wait(1)
        session.pour(0.05)
        session.wait(1)
        XCTAssertEqual(session.step, .bloom)
        session.wait(1)
        XCTAssertEqual(session.step, .fill)
        XCTAssertTrue(session.bloomed)
        XCTAssertEqual(session.bloomWater, 0.25, accuracy: 0.0001)
    }

    func testPouringStraightThroughMissesTheBloom() {
        var session = BrewSession(drink: DrinkMenu.drinks[0])
        session.addGrounds(0.7)
        session.finishGrounds()
        session.pour(1)
        XCTAssertEqual(session.step, .fill)
        XCTAssertFalse(session.bloomed)
        XCTAssertLessThan(Score(session).bloom, 0.5)
    }

    func testOverflowCostsAStarButNeverFails() {
        var session = brewed(DrinkMenu.drinks[0], water: 2)
        XCTAssertGreaterThan(session.spill, 0)
        XCTAssertEqual(session.water, BrewSession.maxWater)
        session.add(.condensedMilk)
        session.add(.ice)
        XCTAssertEqual(Score(session).stars, 2)
        XCTAssertEqual(Score(session).weakest, .water)
    }

    func testWrongIngredientsLowerTheScore() {
        var session = brewed(DrinkMenu.drinks[0])
        session.add(.sugar)
        session.add(.freshMilk)
        XCTAssertFalse(session.finishAdding(stir: true), "The recipe is not complete yet")
        session.add(.condensedMilk)
        session.add(.ice)
        XCTAssertFalse(session.add(.ice), "Each ingredient goes in once")
        XCTAssertTrue(session.finishAdding(stir: true))
        XCTAssertEqual(Score(session).stars, 2)
        XCTAssertEqual(Score(session).weakest, .recipe)
    }

    func testWorstCupStillGetsOneStar() {
        var session = brewed(DrinkMenu.drinks[2], grounds: 1, bloom: 1, water: 2)
        session.add(.sugar)
        session.add(.yogurt)
        session.add(.avocado)
        XCTAssertEqual(Score(session).stars, 1)
    }

    func testYourOwnDrinkAcceptsAnything() {
        var session = brewed(nil)
        XCTAssertTrue(session.missing.isEmpty)
        for ingredient in Ingredient.allCases { XCTAssertTrue(session.add(ingredient)) }
        XCTAssertTrue(session.finishAdding(stir: false))
        XCTAssertEqual(session.step, .served)
    }
}

final class ProgressTests: XCTestCase {
    func testDrinksUnlockOneAfterAnother() {
        var progress = PlayerProgress()
        XCTAssertEqual(progress.unlockedCount, 1)
        for (index, drink) in DrinkMenu.drinks.enumerated() {
            XCTAssertTrue(progress.isUnlocked(drink))
            XCTAssertEqual(progress.nextDrink, drink)
            let opened = progress.record(drink, stars: 1)
            XCTAssertEqual(opened, index + 1 < DrinkMenu.drinks.count ? DrinkMenu.drinks[index + 1] : nil)
        }
        XCTAssertEqual(progress.unlockedCount, 12)
        XCTAssertEqual(progress.cups, 12)
    }

    func testRelaxedModeUnlocksWithoutStars() {
        var progress = PlayerProgress()
        XCTAssertEqual(progress.record(DrinkMenu.drinks[0], stars: nil), DrinkMenu.drinks[1])
        XCTAssertEqual(progress.totalStars, 0)
        XCTAssertTrue(progress.isUnlocked(DrinkMenu.drinks[1]))
    }

    func testBestScoreIsKept() {
        var progress = PlayerProgress()
        progress.record(DrinkMenu.drinks[0], stars: 3)
        XCTAssertNil(progress.record(DrinkMenu.drinks[0], stars: 1))
        progress.record(DrinkMenu.drinks[0], stars: nil)
        XCTAssertEqual(progress.bestStars(for: DrinkMenu.drinks[0]), 3)
        XCTAssertEqual(progress.cups, 3)
    }

    func testMenuIsCompleteOnlyWithEveryStar() {
        var progress = PlayerProgress()
        for drink in DrinkMenu.drinks { progress.record(drink, stars: 3) }
        XCTAssertTrue(progress.isComplete)

        var almost = PlayerProgress()
        for drink in DrinkMenu.drinks { almost.record(drink, stars: drink == DrinkMenu.drinks[5] ? 2 : 3) }
        XCTAssertFalse(almost.isComplete)
        almost.record(DrinkMenu.drinks[5], stars: 3)
        XCTAssertTrue(almost.isComplete)
    }

    func testYourOwnDrinkOnlyCountsACup() {
        var progress = PlayerProgress()
        XCTAssertNil(progress.record(nil, stars: nil))
        XCTAssertEqual(progress.cups, 1)
        XCTAssertEqual(progress.unlockedCount, 1)
    }

    func testSavingAndLoading() throws {
        var progress = PlayerProgress()
        progress.record(DrinkMenu.drinks[0], stars: 2)
        XCTAssertEqual(PlayerProgress(saved: try XCTUnwrap(progress.encoded())), progress)
        XCTAssertEqual(PlayerProgress(saved: nil), PlayerProgress())
        XCTAssertEqual(PlayerProgress(saved: Data("not json".utf8)), PlayerProgress())
        XCTAssertEqual(PlayerProgress(saved: Data("{}".utf8)), PlayerProgress())
    }
}
