import XCTest

/// One order made by touch, and a few pictures of the app in use.
/// The pictures are uploaded by CI, because that is where the app is first seen.
@MainActor
final class SmokeTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    /// Makes the first drink with real presses and drags.
    func testMakeOneCupByTouch() throws {
        launch(["-freshStart"])
        picture("touch-1-menu")
        app.buttons["next-order"].tap()
        XCTAssertTrue(stage.waitForExistence(timeout: 20))

        repeatWhile("add coffee", "more coffee", limit: 10) { hold(1.5) }
        waitUntil("wet", seconds: 10)
        picture("touch-2-grounds")

        // Wet the coffee, then wait for the bloom to finish. One press can be too short on a slow machine.
        repeatWhile("wet the coffee", limit: 5) { hold(1.0) }
        waitUntil("Pour", seconds: 15)
        repeatWhile("Pour", limit: 12) { hold(1.5) }
        picture("touch-3-filled")

        tapLid()
        repeatWhile("lid", limit: 5) { tapLid() }
        picture("touch-4-drip")

        let milk = app.buttons["jar-condensedMilk"]
        XCTAssertTrue(milk.waitForExistence(timeout: 90))
        milk.tap()
        app.buttons["jar-ice"].tap()
        picture("touch-5-add")

        waitWhile("Add", seconds: 15)
        waitWhile("Lovely", seconds: 15)
        repeatWhile("Stir", limit: 40) { swirl() }

        XCTAssertTrue(app.buttons["next"].waitForExistence(timeout: 20))
        picture("touch-6-served")
        app.buttons["back"].tap()
        XCTAssertTrue(app.buttons["next-order"].waitForExistence(timeout: 20))
    }

    /// Lets the app play by itself and takes pictures while things move.
    func testPictures() throws {
        launch(["-freshStart", "-unlockAll", "-autoplay"])
        picture("store-1-menu")
        app.buttons["next-order"].tap()
        XCTAssertTrue(stage.waitForExistence(timeout: 20))
        pause(2)
        picture("store-2-scoop")
        waitUntil("Pour", seconds: 30)
        pause(1.5)
        picture("store-3-pour")
        waitUntil("hurry", seconds: 40)
        pause(2)
        picture("store-4-drip")
        XCTAssertTrue(app.buttons["next"].waitForExistence(timeout: 90))
        pause(1)
        picture("store-5-served")
        app.buttons["clean-view"].tap()
        pause(4)
        picture("store-6-clean")
        app.buttons["show-controls"].tap()
        XCTAssertTrue(app.buttons["clean-view"].waitForExistence(timeout: 10))
    }

    /// The screens that the other two do not reach.
    func testOwnDrinkAndSettings() throws {
        launch(["-freshStart", "-autoplay"])
        app.buttons["Settings"].tap()
        XCTAssertTrue(app.buttons["Done"].waitForExistence(timeout: 20))
        pause(1)
        picture("more-1-settings")
        app.buttons["Done"].tap()
        app.buttons["Relaxed"].tap()
        app.swipeUp()
        app.swipeUp()
        app.swipeUp()
        picture("more-2-menu-end")
        app.buttons["own-drink"].tap()
        XCTAssertTrue(app.buttons["own-serve"].waitForExistence(timeout: 120))
        for jar in ["condensedMilk", "sugar", "ice"] {
            app.buttons["jar-\(jar)"].tap()
            pause(2)
        }
        picture("more-3-own-drink")
        app.buttons["own-serve"].tap()
        XCTAssertTrue(app.buttons["again"].waitForExistence(timeout: 20))
        pause(1)
        picture("more-4-own-served")
    }

    /// Switches to Vietnamese and finds the game still in Vietnamese the next time it opens.
    func testVietnamese() throws {
        launch(["-freshStart", "-autoplay"])
        app.buttons["Settings"].tap()
        XCTAssertTrue(app.buttons["Tiếng Việt"].waitForExistence(timeout: 20))
        app.buttons["Tiếng Việt"].tap()
        XCTAssertTrue(app.buttons["Xong"].waitForExistence(timeout: 20))
        pause(1)
        picture("vi-1-settings")

        app.terminate()
        launch(["-unlockAll", "-autoplay"])
        XCTAssertTrue(app.buttons["Cài đặt"].exists)
        picture("vi-2-menu")
        app.buttons["next-order"].tap()
        XCTAssertTrue(stage.waitForExistence(timeout: 20))
        pause(2)
        picture("vi-3-scoop")
        waitUntil("Rót", seconds: 30)
        pause(1.5)
        picture("vi-4-pour")
        waitUntil("Chạm khi giọt", seconds: 40)
        pause(2)
        picture("vi-5-drip")
        XCTAssertTrue(app.buttons["next"].waitForExistence(timeout: 90))
        pause(1)
        picture("vi-6-served")
    }

    /// Times the old and the new way to draw a cup. The app makes four cups by itself and then
    /// says so. Nothing is asked of it meanwhile, because every question takes time from a frame.
    /// Delete it together with StageBefore.swift.
    func testCompareDrawing() throws {
        let compared = XCTDarwinNotificationExpectation(notificationName: "net.duyet.phin.compared")
        launch(["-freshStart", "-autoplay", "-compareDrawing"])
        app.buttons["next-order"].tap()
        wait(for: [compared], timeout: 300)
    }

    // MARK: Helpers

    private var stage: XCUIElement { app.descendants(matching: .any)["stage"].firstMatch }
    private var hint: String { stage.value as? String ?? "" }

    private func launch(_ arguments: [String]) {
        app.launchArguments = arguments + ["-AppleLanguages", "(en)"]
        app.launch()
        // The words stand before the art is ready, and the button works from then on.
        let ready = expectation(for: NSPredicate(format: "exists == true AND enabled == true"), evaluatedWith: app.buttons["next-order"])
        wait(for: [ready], timeout: 90)
    }

    private func at(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
        app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y))
    }

    private func hold(_ seconds: TimeInterval) {
        at(0.5, 0.45).press(forDuration: seconds)
        pause(1.2)
    }

    private func swirl() {
        at(0.35, 0.6).press(forDuration: 0.05, thenDragTo: at(0.65, 0.6))
        at(0.65, 0.6).press(forDuration: 0.05, thenDragTo: at(0.35, 0.6))
    }

    /// The lid lies on the table to the lower left of the glass.
    private func tapLid() {
        let size = app.frame.size
        let unit = min(size.width / 390, size.height / 640)
        let height = size.height / unit
        let scale = min(1.08, max(0.76, height / 844))
        let x = (size.width / unit / 2 - 100 * scale) * unit
        let y = (height * 0.785 + 45 * scale) * unit
        at(x / size.width, y / size.height).tap()
        pause(0.5)
    }

    private func repeatWhile(_ words: String..., limit: Int, _ action: () -> Void) {
        var count = 0
        while words.contains(where: { hint.contains($0) }) && count < limit {
            action()
            count += 1
        }
        XCTAssertFalse(words.contains { hint.contains($0) }, "Still at: \(hint)")
    }

    private func waitWhile(_ word: String, seconds: TimeInterval) {
        let end = Date(timeIntervalSinceNow: seconds)
        while hint.contains(word) && Date() < end { pause(0.3) }
        XCTAssertFalse(hint.contains(word), "Still at: \(hint)")
    }

    private func waitUntil(_ word: String, seconds: TimeInterval) {
        let end = Date(timeIntervalSinceNow: seconds)
        while !hint.contains(word) && Date() < end { pause(0.2) }
        XCTAssertTrue(hint.contains(word), "Now at: \(hint)")
    }

    private func pause(_ seconds: TimeInterval) {
        RunLoop.current.run(until: Date(timeIntervalSinceNow: seconds))
    }

    private func picture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        // Where everything is, in words. CI prints it.
        let places = XCTAttachment(string: app.debugDescription)
        places.name = "places-" + name
        places.lifetime = .keepAlways
        add(places)
    }
}
