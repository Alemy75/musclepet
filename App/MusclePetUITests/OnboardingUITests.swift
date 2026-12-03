import XCTest

/// The first launch: welcome, naming the beaver, the palm guide, the start.
@MainActor
final class OnboardingUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testFirstLaunchOnboarding() {
        let app = XCUIApplication()
        app.launchArguments = ["-resetData", "-skipReminderPrompt"]
        app.launch()

        let next = app.buttons["onboardingNext"]
        XCTAssertTrue(next.waitForExistence(timeout: 15))
        attach(app, "1-welcome")
        next.tap()

        let field = app.textFields["onboardingName"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        XCTAssertEqual(field.value as? String, "Бобби")
        field.tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 12))
        field.typeText("Пончик")
        attach(app, "2-name")
        next.tap()

        XCTAssertTrue(app.images["palm-guide"].waitForExistence(timeout: 5))
        attach(app, "3-palm")
        next.tap()

        let start = app.buttons["onboardingStart"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        attach(app, "4-start")
        start.tap()

        let hud = app.descendants(matching: .any)["hud"]
        XCTAssertTrue(hud.waitForExistence(timeout: 5))
        XCTAssertEqual(hud.label, "Пончик, дней силы: 0")
        attach(app, "5-home")
    }

    private func attach(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
