import XCTest

/// The calendar opened from the home screen shows seeded strength days.
@MainActor
final class CalendarUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    /// "Today" is pinned to 15 December 2026, so the three seeded days (the 11th–13th: they end
    /// the day before yesterday) are always in the shown month.
    func testCalendarShowsStrengthDays() {
        let app = XCUIApplication()
        app.launchArguments = ["-resetData", "-skipReminderPrompt", "-skipOnboarding", "-debugToday", "20261215",
                               "-seedStrengthDays", "3"]
        app.launch()
        let open = app.buttons["openCalendar"]
        XCTAssertTrue(open.waitForExistence(timeout: 15))
        open.tap()
        XCTAssertTrue(app.descendants(matching: .any)["calendar"].waitForExistence(timeout: 5))

        for day in ["20261211", "20261212", "20261213"] {
            XCTAssertEqual(app.descendants(matching: .any)["day-\(day)"].value as? String, "день силы", day)
        }
        XCTAssertEqual(app.descendants(matching: .any)["day-20261214"].value as? String, "пусто")
        let today = app.descendants(matching: .any)["day-20261215"]
        XCTAssertEqual(today.value as? String, "пусто")
        XCTAssertEqual(today.label, "15 декабря, сегодня")
        XCTAssertEqual(app.descendants(matching: .any)["day-20261216"].value as? String, "впереди")
        XCTAssertTrue(app.staticTexts["Декабрь 2026"].exists)
        attach(app, "calendar")
    }

    /// The largest text on the smallest phone: a look at "31" in its cell.
    func testCalendarLargestText() {
        let app = XCUIApplication()
        app.launchArguments = ["-resetData", "-skipReminderPrompt", "-skipOnboarding", "-debugToday", "20261215",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        let open = app.buttons["openCalendar"]
        XCTAssertTrue(open.waitForExistence(timeout: 15))
        open.tap()
        XCTAssertTrue(app.descendants(matching: .any)["calendar"].waitForExistence(timeout: 5))
        let last = app.descendants(matching: .any)["day-20261231"]
        for _ in 0..<6 where !last.isHittable { app.swipeUp() }     // the grid is lazy: scroll to the last week
        XCTAssertTrue(last.exists)
        attach(app, "calendar-largest-text")
        XCTAssertLessThanOrEqual(last.frame.maxX, app.windows.firstMatch.frame.maxX)
    }

    private func attach(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
