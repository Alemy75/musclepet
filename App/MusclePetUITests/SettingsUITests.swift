import XCTest

/// Settings open from the name plate; renaming the beaver shows up on the home screen.
@MainActor
final class SettingsUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testRenameInSettings() {
        let app = XCUIApplication()
        app.launchArguments = ["-resetData", "-skipReminderPrompt", "-skipOnboarding"]
        app.launch()
        let plate = app.buttons["hud"]
        XCTAssertTrue(plate.waitForExistence(timeout: 15))
        tapWhenHittable(plate)

        let field = app.textFields["settingsName"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Откроется, когда бобёр вырастет"].exists)
        field.tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 12))
        field.typeText("Пончик")
        attach(app, "settings")
        app.buttons["settingsDone"].tap()

        XCTAssertTrue(plate.waitForExistence(timeout: 5))
        XCTAssertEqual(plate.label, "Пончик, дней силы: 0")
    }

    func testReminderSettings() {
        let app = XCUIApplication()
        app.launchArguments = ["-resetData", "-skipReminderPrompt", "-skipOnboarding"]
        app.launch()
        let plate = app.buttons["hud"]
        XCTAssertTrue(plate.waitForExistence(timeout: 15))
        tapWhenHittable(plate)

        let toggle = app.switches["settingsReminders"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["settingsMidday"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["settingsEvening"].exists)
        attach(app, "settings-reminders")
        toggle.switches.firstMatch.tap()
        XCTAssertFalse(app.descendants(matching: .any)["settingsMidday"].waitForExistence(timeout: 2))
    }

    func testDebugSeed() {
        let app = XCUIApplication()
        app.launchArguments = ["-resetData", "-skipReminderPrompt", "-skipOnboarding"]
        app.launch()
        let plate = app.buttons["hud"]
        XCTAssertTrue(plate.waitForExistence(timeout: 15))
        tapWhenHittable(plate)

        let seed = app.buttons["debugSeed6"]
        XCTAssertTrue(app.buttons["settingsDone"].waitForExistence(timeout: 5))
        for _ in 0..<6 where !seed.isHittable { app.swipeUp() }
        attach(app, "debug-section")
        seed.tap()
        let confirm = app.buttons["debugConfirm"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 3))
        confirm.tap()
        app.buttons["settingsDone"].tap()

        XCTAssertTrue(plate.waitForExistence(timeout: 5))
        XCTAssertEqual(plate.label, "Бобби, дней силы: 6")
    }

    func testDebugWipeAsksFirst() {                          // final review: the owner's everyday build is Debug
        let app = XCUIApplication()
        app.launchArguments = ["-resetData", "-skipReminderPrompt", "-skipOnboarding", "-seedStrengthDays", "3"]
        app.launch()
        let plate = app.buttons["hud"]
        XCTAssertTrue(plate.waitForExistence(timeout: 15))
        tapWhenHittable(plate)
        XCTAssertTrue(app.buttons["settingsDone"].waitForExistence(timeout: 5))
        let wipe = app.buttons["debugWipe"]
        for _ in 0..<8 where !(wipe.exists && wipe.isHittable) { app.swipeUp() }
        wipe.tap()

        let confirm = app.buttons["debugConfirm"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 3), "wiped without asking")
        attach(app, "debug-wipe-confirmation")
        // iOS 26 shows the dialog as a menu at the button, often without a cancel button: tap away
        let cancel = app.buttons["debugCancel"].firstMatch
        if cancel.exists { cancel.tap() } else { app.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.12)).tap() }
        XCTAssertFalse(confirm.waitForExistence(timeout: 1))
        app.buttons["settingsDone"].tap()
        XCTAssertTrue(plate.waitForExistence(timeout: 5))
        XCTAssertEqual(plate.label, "Бобби, дней силы: 3")
    }

    func testAdultSettingsLargestText() {                   // plan 3 review: −/+ were cut at large text
        let app = XCUIApplication()
        app.launchArguments = ["-resetData", "-skipReminderPrompt", "-skipOnboarding", "-seedStrengthDays", "33",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        let done = app.buttons["evolutionDone"]
        XCTAssertTrue(done.waitForExistence(timeout: 15))
        done.tap()
        let right = app.buttons["ceilingRight"]
        XCTAssertTrue(right.waitForExistence(timeout: 5))
        for _ in 0..<6 where !right.isHittable { app.swipeUp() }
        right.tap()

        let plate = app.buttons["hud"]
        XCTAssertTrue(plate.waitForExistence(timeout: 5))
        tapWhenHittable(plate)
        let up = app.buttons["settingsGoalUp"]
        XCTAssertTrue(up.waitForExistence(timeout: 5))
        attach(app, "settings-adult-largest-text")
        XCTAssertGreaterThanOrEqual(up.frame.width, 44)
        XCTAssertGreaterThanOrEqual(up.frame.height, 44)
        XCTAssertGreaterThanOrEqual(app.buttons["settingsGoalDown"].frame.height, 44)
    }

    /// The name plate can exist a moment before it takes taps (a tap then misses: hit point {-1,-1}).
    private func tapWhenHittable(_ element: XCUIElement) {
        let hittable = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isHittable == true"), object: element)
        XCTAssertEqual(XCTWaiter().wait(for: [hittable], timeout: 5), .completed, "not hittable: \(element)")
        element.tap()
    }

    private func attach(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
