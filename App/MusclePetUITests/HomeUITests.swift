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
        app.launchArguments = ["-resetData"]
        app.launch()

        let add = app.buttons["addPalm"]
        let count = app.staticTexts["palmsCount"]
        XCTAssertTrue(add.waitForExistence(timeout: 15))
        XCTAssertEqual(count.label, "0 из 2 ладоней")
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
        app.launchArguments = []
        app.launch()
        XCTAssertTrue(count.waitForExistence(timeout: 15))
        XCTAssertEqual(count.label, "1 из 2 ладоней")      // today: two logged, one undone
        attach(app, "4-after-relaunch")
    }

    private func attach(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
