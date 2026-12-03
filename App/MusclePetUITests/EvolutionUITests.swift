import XCTest

/// The full-screen evolution and the ceiling question, driven from seeded history.
@MainActor
final class EvolutionUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testSeventhStrengthDayShowsEvolution() {
        let app = XCUIApplication()
        app.launchArguments = ["-resetData", "-skipOnboarding", "-seedStrengthDays", "6"]
        app.launch()
        let add = app.buttons["addPalm"]
        XCTAssertTrue(add.waitForExistence(timeout: 15))
        add.tap()
        add.tap()

        let evolution = app.otherElements["evolution"]
        XCTAssertTrue(evolution.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Бобби стал подростком!"].exists)
        XCTAssertTrue(app.staticTexts["Со следующего дня норма — 3 ладони"].exists)
        attach(app, "evolution-teen")

        app.buttons["evolutionDone"].tap()
        XCTAssertFalse(evolution.waitForExistence(timeout: 1))
        XCTAssertEqual(app.descendants(matching: .any)["hud"].label, "Бобби, дней силы: 7")
        attach(app, "after-evolution")
    }

    func testCeilingQuestionAfterEvolution() {
        let app = XCUIApplication()
        app.launchArguments = ["-resetData", "-skipOnboarding", "-seedStrengthDays", "33"]
        app.launch()
        XCTAssertTrue(app.otherElements["evolution"].waitForExistence(timeout: 15))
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

    private func attach(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
