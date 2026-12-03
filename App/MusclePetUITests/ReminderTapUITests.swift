import XCTest

/// A tapped reminder opens the app (final review #1: the delegate must answer the system on
/// the main thread, or UIKit aborts).
@MainActor
final class ReminderTapUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testTappingReminderOpensApp() {
        let app = XCUIApplication()
        app.launchArguments = ["-resetData", "-skipReminderPrompt", "-skipOnboarding"]
        app.launch()
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")

        let plate = app.buttons["hud"]
        XCTAssertTrue(plate.waitForExistence(timeout: 15))
        let hittable = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isHittable == true"), object: plate)
        XCTAssertEqual(XCTWaiter().wait(for: [hittable], timeout: 5), .completed)
        plate.tap()
        XCTAssertTrue(app.buttons["settingsDone"].waitForExistence(timeout: 5))
        let samples = app.buttons["debugSampleReminders"]
        for _ in 0..<8 where !(samples.exists && samples.isHittable) { app.swipeUp() }   // the form builds rows lazily
        samples.tap()
        // first run on this simulator: the system asks about notifications
        let allow = springboard.alerts.buttons.element(boundBy: 1)
        if allow.waitForExistence(timeout: 3) { allow.tap() }
        app.buttons["settingsDone"].tap()

        XCUIDevice.shared.press(.home)
        let banner = springboard.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", "Бобби")).firstMatch      // any of the three samples
        XCTAssertTrue(banner.waitForExistence(timeout: 20), "no reminder banner: are notifications allowed on this simulator?")
        banner.tap()

        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
        sleep(3)                                                    // a main-thread abort would come right after
        XCTAssertEqual(app.state, .runningForeground, "the app died after the tap")
        XCTAssertTrue(app.buttons["hud"].waitForExistence(timeout: 5))
    }
}
