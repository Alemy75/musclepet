import XCTest

/// The full-screen evolution and the ceiling question, driven from seeded history.
@MainActor
final class EvolutionUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testSeventhStrengthDayShowsEvolution() {
        let app = XCUIApplication()
        app.launchArguments = ["-resetData", "-skipReminderPrompt", "-skipOnboarding", "-seedStrengthDays", "6"]
        app.launch()
        let add = app.buttons["addPalm"]
        XCTAssertTrue(add.waitForExistence(timeout: 15))
        add.tap()
        add.tap()

        let evolution = app.descendants(matching: .any)["evolution"]
        XCTAssertTrue(evolution.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Бобби стал подростком!"].exists)
        XCTAssertTrue(app.staticTexts["Со следующего дня норма — 3 ладони"].exists)
        XCTAssertTrue(app.staticTexts["Новая цель — вода: 6 стаканов в день"].exists)
        attach(app, "evolution-teen")
        // nothing under the evolution can be used, not even blind with VoiceOver (final review #2).
        // UI tests list elements hidden from VoiceOver too, so the check is that they are disabled.
        XCTAssertFalse(add.isEnabled, "a palm can be logged under the evolution")
        XCTAssertFalse(app.descendants(matching: .any)["hud"].isEnabled, "settings open under the evolution")

        app.buttons["evolutionDone"].tap()
        XCTAssertFalse(evolution.waitForExistence(timeout: 1))
        XCTAssertTrue(add.isEnabled)
        XCTAssertEqual(app.descendants(matching: .any)["hud"].label, "Бобби, дней силы: 7")
        attach(app, "after-evolution")
    }

    func testCeilingQuestionAfterEvolution() {
        let app = XCUIApplication()
        app.launchArguments = ["-resetData", "-skipReminderPrompt", "-skipOnboarding", "-seedStrengthDays", "33"]
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)["evolution"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["Бобби стал взрослым!"].exists)
        let ceiling = app.descendants(matching: .any)["ceiling"]
        XCTAssertFalse(ceiling.exists)                              // never both at once
        app.buttons["evolutionDone"].tap()

        XCTAssertTrue(ceiling.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Сейчас — 4 ладони в день."].exists)
        attach(app, "ceiling-question")
        app.buttons["ceilingLess"].tap()
        XCTAssertFalse(ceiling.waitForExistence(timeout: 2))
    }

    func testEvolutionAtLargestText() {                      // final review #3: run it on the iPhone SE too
        let app = XCUIApplication()
        app.launchArguments = ["-resetData", "-skipReminderPrompt", "-skipOnboarding", "-seedStrengthDays", "6",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        let add = app.buttons["addPalm"]
        XCTAssertTrue(add.waitForExistence(timeout: 15))
        add.tap()
        add.tap()

        let evolution = app.descendants(matching: .any)["evolution"]
        XCTAssertTrue(evolution.waitForExistence(timeout: 5))
        sleep(1)                                                    // let the beaver grow into the new stage
        attach(app, "evolution-largest-text")
        XCTAssertGreaterThanOrEqual(evolution.images["beaver"].frame.height, 120, "the beaver is squeezed")
        // neither line fits on one row at this size: both must wrap, never end in "…"
        let largest = UITraitCollection(preferredContentSizeCategory: .accessibilityExtraExtraExtraLarge)
        let titleLine = UIFont.preferredFont(forTextStyle: .title1, compatibleWith: largest).lineHeight
        let goalLine = UIFont.preferredFont(forTextStyle: .headline, compatibleWith: largest).lineHeight
        let title = evolution.staticTexts["Бобби стал подростком!"].frame.height
        let goal = evolution.staticTexts["Со следующего дня норма — 3 ладони"].frame.height
        XCTAssertGreaterThanOrEqual(title, 1.9 * titleLine, "the title is cut: \(title) pt for \(titleLine) pt lines")
        XCTAssertGreaterThanOrEqual(goal, 2.9 * goalLine, "the goal is cut: \(goal) pt for \(goalLine) pt lines")
        let done = app.buttons["evolutionDone"]
        XCTAssertTrue(done.isHittable)
        XCTAssertLessThanOrEqual(done.frame.maxY, app.windows.firstMatch.frame.maxY)
        done.tap()
        XCTAssertFalse(evolution.waitForExistence(timeout: 1))
    }

    private func attach(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
