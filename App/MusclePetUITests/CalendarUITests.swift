import XCTest

/// The calendar opened from the home screen shows seeded strength days.
@MainActor
final class CalendarUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testCalendarShowsStrengthDays() {
        let app = XCUIApplication()
        app.launchArguments = ["-resetData", "-skipReminderPrompt", "-skipOnboarding", "-seedStrengthDays", "3"]
        app.launch()
        let open = app.buttons["openCalendar"]
        XCTAssertTrue(open.waitForExistence(timeout: 15))
        open.tap()
        XCTAssertTrue(app.descendants(matching: .any)["calendar"].waitForExistence(timeout: 5))

        // Seeded days end the day before yesterday (app day, 04:00 boundary); count those in this month.
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        var now = Date()
        if calendar.component(.hour, from: now) < 4 { now = calendar.date(byAdding: .day, value: -1, to: now)! }
        let thisMonth = calendar.component(.month, from: now)
        let seeded = (2...4).map { calendar.date(byAdding: .day, value: -$0, to: now)! }
        for date in seeded where calendar.component(.month, from: date) == thisMonth {
            let c = calendar.dateComponents([.year, .month, .day], from: date)
            let id = String(format: "day-%04d%02d%02d", c.year!, c.month!, c.day!)
            XCTAssertEqual(app.descendants(matching: .any)[id].value as? String, "день силы", id)
        }
        let todayParts = calendar.dateComponents([.year, .month, .day], from: now)
        let todayID = String(format: "day-%04d%02d%02d", todayParts.year!, todayParts.month!, todayParts.day!)
        XCTAssertEqual(app.descendants(matching: .any)[todayID].value as? String, "пусто")
        attach(app, "calendar")
    }

    private func attach(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
