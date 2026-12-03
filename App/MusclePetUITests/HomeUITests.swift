import XCTest

/// Drives the real home screen in the simulator: logging, undo, yesterday and persistence.
/// Screenshots are attached to the test result for visual review.
@MainActor
final class HomeUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testLogUndoYesterdayAndRelaunch() {
        let app = XCUIApplication()
        app.launchArguments = ["-resetData", "-skipReminderPrompt", "-skipOnboarding"]
        app.launch()

        let add = app.buttons["addPalm"]
        let count = app.staticTexts["palmsCount"]
        XCTAssertTrue(add.waitForExistence(timeout: 15))
        XCTAssertEqual(count.label, "0 из 2 ладоней")
        XCTAssertEqual(app.images["beaver"].label, "Бобби, малыш, ждёт")      // VoiceOver hears stage and mood
        attach(app, "1-fresh")

        add.tap()
        add.tap()
        XCTAssertEqual(count.label, "2 из 2 ладоней")
        attach(app, "2-goal-reached")

        app.buttons["undo"].tap()
        XCTAssertEqual(count.label, "1 из 2 ладоней")

        app.buttons["Вчера"].tap()
        XCTAssertEqual(count.label, "0 из 2 ладоней")
        add.tap()
        XCTAssertEqual(count.label, "1 из 2 ладоней")
        attach(app, "3-yesterday")

        app.terminate()
        app.launchArguments = ["-skipReminderPrompt"]                  // keep the data, no system question
        app.launch()
        XCTAssertTrue(count.waitForExistence(timeout: 15))
        XCTAssertEqual(count.label, "1 из 2 ладоней")      // today: two logged, one undone
        attach(app, "4-after-relaunch")
    }

    func testTenPalmsFitOnScreen() {                         // final review #4
        let app = XCUIApplication()
        app.launchArguments = ["-resetData", "-skipReminderPrompt", "-skipOnboarding"]
        app.launch()
        let add = app.buttons["addPalm"]
        XCTAssertTrue(add.waitForExistence(timeout: 15))
        for _ in 0..<10 { add.tap() }
        XCTAssertEqual(app.staticTexts["palmsCount"].label, "10 из 2 ладоней")
        let screen = app.windows.firstMatch.frame
        let panel = app.otherElements["panel"].frame
        attach(app, "5-ten-palms")
        // the card keeps its 14 pt side margins: the palm row must shrink, never push the card out
        XCTAssertGreaterThanOrEqual(panel.minX, screen.minX + 13.5)
        XCTAssertLessThanOrEqual(panel.maxX, screen.maxX - 13.5)
    }

    func testLargeTextKeepsBeaverClear() {                   // final review #5
        let app = XCUIApplication()
        app.launchArguments = ["-resetData", "-skipReminderPrompt", "-skipOnboarding", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        XCTAssertTrue(app.buttons["addPalm"].waitForExistence(timeout: 15))
        let beaver = app.images["beaver"].frame
        let hud = app.descendants(matching: .any)["hud"].frame
        let panel = app.otherElements["panel"].frame
        attach(app, "6-large-text")
        XCTAssertGreaterThanOrEqual(beaver.minY, hud.maxY, "beaver runs under the name plate")
        XCTAssertLessThanOrEqual(beaver.maxY, panel.minY + 1, "panel covers the beaver")
    }

    func testWaterRowForTeen() {                             // plan 7: water opens with the teen evolution
        let app = XCUIApplication()
        app.launchArguments = ["-resetData", "-skipReminderPrompt", "-skipOnboarding", "-seedStrengthDays", "6"]
        app.launch()
        let add = app.buttons["addPalm"]
        XCTAssertTrue(add.waitForExistence(timeout: 15))
        XCTAssertFalse(app.buttons["addGlass"].exists)
        add.tap()
        add.tap()
        let done = app.buttons["evolutionDone"]
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        done.tap()

        let glass = app.buttons["addGlass"]
        XCTAssertTrue(glass.waitForExistence(timeout: 5))
        glass.tap()
        XCTAssertEqual(app.staticTexts["glassesCount"].label, "1 из 6 стаканов")
        attach(app, "7-water")
    }

    func testLargeTextWithWater() {                          // plan 7 Review Focus 5: run on the iPhone SE too
        let app = XCUIApplication()
        app.launchArguments = ["-resetData", "-skipReminderPrompt", "-skipOnboarding", "-seedStrengthDays", "7",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        let done = app.buttons["evolutionDone"]
        XCTAssertTrue(done.waitForExistence(timeout: 15))       // the 7th day is back-filled: evolution at once
        done.tap()
        let glass = app.buttons["addGlass"]
        XCTAssertTrue(glass.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["addPalm"].isHittable)
        // a panel that has to scroll is a ScrollView to UI tests, otherwise an Other
        let panelElement = app.descendants(matching: .any).matching(identifier: "panel").firstMatch
        let beaver = app.images["beaver"].frame
        // the tallest panel scrolls inside its card: "+ стакан" is reachable, never cut off
        for _ in 0..<4 where !glass.isHittable { panelElement.swipeUp() }
        XCTAssertTrue(glass.isHittable)
        let hud = app.descendants(matching: .any)["hud"].frame
        let panel = panelElement.frame
        attach(app, "8-large-text-water")
        XCTAssertGreaterThanOrEqual(beaver.minY, hud.maxY, "beaver runs under the name plate")
        XCTAssertLessThanOrEqual(beaver.maxY, panel.minY + 1, "panel covers the beaver")
    }

    private func attach(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
