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
            XCTAssertEqual(progress.nextDrink(scored: true), drink)
            XCTAssertEqual(progress.nextDrink(scored: false), drink)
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

    /// Every drink served once, in the order of the menu.
    private func wholeMenu(stars: (Int) -> Int?) -> PlayerProgress {
        var progress = PlayerProgress()
        for (index, drink) in DrinkMenu.drinks.enumerated() { progress.record(drink, stars: stars(index)) }
        return progress
    }

    /// Takes the next order `count` times and returns the places on the menu. Every cup earns `stars`.
    private func orders(_ count: Int, from progress: inout PlayerProgress, stars: Int?) -> [Int] {
        (0..<count).map { _ in
            let drink = progress.nextDrink(scored: stars != nil)
            progress.record(drink, stars: stars)
            return DrinkMenu.drinks.firstIndex(of: drink)!
        }
    }

    func testAfterTheWholeMenuEveryDrinkTakesItsTurn() {
        var relaxed = wholeMenu { _ in nil }
        XCTAssertEqual(orders(13, from: &relaxed, stars: nil), Array(0..<12) + [0])
        var complete = wholeMenu { _ in 3 }
        XCTAssertEqual(orders(13, from: &complete, stars: 3), Array(0..<12) + [0])
    }

    func testADrinkPickedFromTheMenuGoesToTheBackOfTheLine() {
        var progress = wholeMenu { _ in 3 }
        progress.record(DrinkMenu.drinks[0], stars: 3)
        progress.record(nil, stars: nil)
        XCTAssertEqual(orders(12, from: &progress, stars: 3), Array(1..<12) + [0])
    }

    func testDrinksThatMissAStarGoFirstButNotTwiceInARow() {
        var stuck = wholeMenu { $0 == 5 ? 2 : 3 }
        XCTAssertEqual(orders(5, from: &stuck, stars: 2), [5, 0, 5, 1, 5])
        var improving = wholeMenu { [3, 7].contains($0) ? 1 : 3 }
        XCTAssertEqual(orders(4, from: &improving, stars: 3), [3, 7, 0, 1])
        var relaxed = wholeMenu { [3, 7].contains($0) ? 1 : 3 }
        XCTAssertEqual(orders(4, from: &relaxed, stars: nil), [0, 1, 2, 3], "Without scores, stars do not matter")
    }

    func testTurnsAreKeptInTheSave() {
        var progress = wholeMenu { _ in 3 }
        _ = orders(2, from: &progress, stars: 3)
        let opened = PlayerProgress(saved: progress.encoded())
        XCTAssertEqual(opened.nextDrink(scored: true), DrinkMenu.drinks[2])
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

final class DailyLifeTests: XCTestCase {
    private func served(_ count: Int) -> PlayerProgress {
        var progress = PlayerProgress()
        for drink in DrinkMenu.drinks.prefix(count) { progress.record(drink, stars: 2) }
        return progress
    }

    /// A perfect cup of the first drink, with some drops caught.
    private func cup(caught: Int, grounds: Double = 0.7) -> Score {
        var session = BrewSession(drink: DrinkMenu.drinks[0])
        session.catchDrop(caught + 1)
        session.addGrounds(grounds)
        session.finishGrounds()
        session.pour(0.25)
        session.wait(BrewSession.bloomSeconds)
        session.pour(0.75)
        session.placeLid()
        for run in 0..<caught { session.catchDrop(run + 1) }
        session.catchDrop(1)
        session.drip(1)
        session.add(.condensedMilk)
        session.add(.ice)
        session.finishAdding(stir: true)
        session.stir(1)
        return Score(session)
    }

    func testGoldSealNeedsAPerfectCupAndFullAroma() {
        XCTAssertTrue(cup(caught: BrewSession.aromaGoal).isSealed)
        XCTAssertFalse(cup(caught: BrewSession.aromaGoal - 1).isSealed, "A tap before the drip does not count")
        XCTAssertFalse(cup(caught: 20, grounds: 0.95).isSealed)
        XCTAssertEqual(cup(caught: 0).stars, 3, "Catching drops is never needed for stars")
    }

    func testTastesNeverSpoilADrink() {
        for taste in Taste.allCases {
            let orders = DrinkMenu.drinks.compactMap { taste.order($0) }
            XCTAssertFalse(orders.isEmpty)
            for order in orders {
                XCTAssertNotEqual(order, DrinkMenu.drink(id: order.id), "The order must differ")
                XCTAssertTrue((0.4...0.9).contains(order.grounds), order.id)
                XCTAssertFalse(order.ingredients.isEmpty, order.id)
                XCTAssertTrue(Set(DrinkMenu.tray(for: order, withExtras: true)).isSuperset(of: order.ingredients), order.id)
            }
        }
    }

    func testRegularsComeInTurnAndStayUntilServed() throws {
        XCTAssertNil(served(1).visitor)
        var progress = served(12)
        var seen: [String] = []
        for _ in Regular.all {
            let visit = try XCTUnwrap(progress.visitor)
            XCTAssertEqual(progress.visitor, visit)
            XCTAssertEqual(progress.welcome(visit.regular), visit.regular.stories[0])
            seen.append(visit.regular.id)
        }
        XCTAssertEqual(Set(seen).count, Regular.all.count)
        let back = try XCTUnwrap(progress.visitor)
        XCTAssertEqual(progress.welcome(back.regular), back.regular.stories[1])
    }

    func testAnOrderToTasteCountsForTheDrink() {
        var progress = served(1)
        let order = Taste.strong.order(DrinkMenu.drinks[0])!
        XCTAssertTrue(progress.isUnlocked(order))
        progress.record(order, stars: 3, sealed: true)
        XCTAssertEqual(progress.bestStars(for: DrinkMenu.drinks[0]), 3)
        XCTAssertTrue(progress.hasSeal(DrinkMenu.drinks[0]))
    }

    func testCupOfTheDayIsOpenAndStampedOnce() {
        XCTAssertNil(PlayerProgress().cupOfTheDay(9000))
        var progress = served(12)
        for day in 9000..<9030 {
            let drink = progress.cupOfTheDay(day)!
            XCTAssertNotEqual(drink, progress.cupOfTheDay(day + 1))
            XCTAssertFalse(progress.stamp(day, for: progress.cupOfTheDay(day + 1)!))
            XCTAssertTrue(progress.stamp(day, for: drink))
            XCTAssertFalse(progress.stamp(day, for: drink))
        }
        for day in 9000..<9030 { XCTAssertTrue(served(3).isUnlocked(served(3).cupOfTheDay(day)!)) }
    }

    /// On day 9002 the pick would move from the first drink to the third when the third one opens.
    func testCupOfTheDayStaysWhenADrinkOpens() {
        var progress = served(1)
        progress.keepCup(of: 9002)
        XCTAssertEqual(progress.cupOfTheDay(9002), DrinkMenu.drinks[0])
        XCTAssertEqual(progress.record(DrinkMenu.drinks[1], stars: 3), DrinkMenu.drinks[2])
        progress.keepCup(of: 9002)
        XCTAssertEqual(progress.cupOfTheDay(9002), DrinkMenu.drinks[0])

        var reopened = PlayerProgress(saved: progress.encoded())
        reopened.keepCup(of: 9002)
        XCTAssertEqual(reopened.cupOfTheDay(9002), DrinkMenu.drinks[0])
        XCTAssertTrue(reopened.stamp(9002, for: DrinkMenu.drinks[0]))

        reopened.keepCup(of: 9005)
        XCTAssertEqual(reopened.cupOfTheDay(9005), DrinkMenu.drinks[2], "A new day picks from every open drink")
    }

    func testASaveFromEarlierTodayKeepsTheCupItShowed() {
        var old = PlayerProgress(saved: Data(#"{"stars":{"sua-da":2},"cups":1,"days":[9001]}"#.utf8))
        old.keepCup(of: 9002)
        old.record(DrinkMenu.drinks[1], stars: 2)
        XCTAssertEqual(old.cupOfTheDay(9002), DrinkMenu.drinks[0])
    }

    func testTheFirstCupBringsACupOfTheDay() {
        var progress = PlayerProgress()
        progress.keepCup(of: 9002)
        XCTAssertNil(progress.cupOfTheDay(9002))
        progress.record(DrinkMenu.drinks[0], stars: 2)
        progress.keepCup(of: 9002)
        progress.record(DrinkMenu.drinks[1], stars: 2)
        XCTAssertEqual(progress.cupOfTheDay(9002), DrinkMenu.drinks[0])
    }

    func testOldSavesStillOpen() {
        let old = PlayerProgress(saved: Data(#"{"stars":{"sua-da":3},"cups":4}"#.utf8))
        XCTAssertEqual(old.cups, 4)
        XCTAssertEqual(old.bestStars(for: DrinkMenu.drinks[0]), 3)
        XCTAssertTrue(old.days.isEmpty)
    }

    func testAWholeMenuSavedBeforeTurnsStartsFromTheTop() {
        let stars = DrinkMenu.drinks.map { "\"\($0.id)\":3" }.joined(separator: ",")
        var old = PlayerProgress(saved: Data("{\"stars\":{\(stars)},\"cups\":30}".utf8))
        XCTAssertEqual(old.nextDrink(scored: true), DrinkMenu.drinks[0])
        old.record(DrinkMenu.drinks[0], stars: 3)
        XCTAssertEqual(old.nextDrink(scored: true), DrinkMenu.drinks[1])
    }
}
