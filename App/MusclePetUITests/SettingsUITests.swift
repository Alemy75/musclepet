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
        plate.tap()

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
        plate.tap()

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
        plate.tap()

        let seed = app.buttons["debugSeed6"]
        XCTAssertTrue(app.buttons["settingsDone"].waitForExistence(timeout: 5))
        for _ in 0..<6 where !seed.isHittable { app.swipeUp() }
        attach(app, "debug-section")
        seed.tap()
        app.buttons["settingsDone"].tap()

        XCTAssertTrue(plate.waitForExistence(timeout: 5))
        XCTAssertEqual(plate.label, "Бобби, дней силы: 6")
    }

    private func attach(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
