import Foundation
import Testing
@testable import MusclePetCore

/// Which reminders to schedule (design §7). Berlin, a new baby beaver (goal 2).
struct ReminderTests {
    private let engine = ProgressEngine()
    private let clock = DayClock(calendar: berlinCalendar())
    private let profile = ProfileState(createdDay: d(2026, 11, 1))

    private func plan(_ time: String, _ days: [DayKey: DayLog] = [:],
                      _ settings: ReminderSettings = ReminderSettings()) -> [PlannedReminder] {
        engine.reminders(now: at(time, berlinCalendar()), clock: clock, days: days, profile: profile, settings: settings)
    }

    private func fire(_ y: Int, _ m: Int, _ day: Int, _ hour: Int, _ minute: Int = 0) -> DateComponents {
        DateComponents(year: y, month: m, day: day, hour: hour, minute: minute)
    }

    @Test func morningPlansThreeDaysAndMissYou() {
        let planned = plan("2026-12-03 09:00")
        #expect(planned.map(\.id) == [
            "reminder-midday-20261203", "reminder-evening-20261203",
            "reminder-midday-20261204", "reminder-evening-20261204",
            "reminder-midday-20261205", "reminder-evening-20261205",
            "reminder-missYou-20261210",
        ])
        #expect(planned[0].fireAt == fire(2026, 12, 3, 13))
        #expect(planned[1].fireAt == fire(2026, 12, 3, 19))
        #expect(planned[6].fireAt == fire(2026, 12, 10, 13))
        #expect(planned.filter { $0.kind == .evening }.allSatisfy { $0.palmsLeft == 2 })
    }

    @Test func afternoonWithOnePalm() {
        let planned = plan("2026-12-03 14:00", [d(2026, 12, 3): DayLog(palms: 1, goal: 2)])
        let today = planned.filter { $0.day == d(2026, 12, 3) }
        #expect(today.map(\.kind) == [.evening])
        #expect(today.first?.palmsLeft == 1)
        #expect(planned.filter { $0.day == d(2026, 12, 4) }.count == 2)
    }

    @Test func goalReachedNothingToday() {
        let planned = plan("2026-12-03 10:00", [d(2026, 12, 3): DayLog(palms: 2, goal: 2)])
        #expect(planned.filter { $0.day == d(2026, 12, 3) }.isEmpty)
        #expect(planned.filter { $0.day == d(2026, 12, 4) }.map(\.kind) == [.midday, .evening])
    }

    @Test func lateEveningSkipsToday() {
        #expect(plan("2026-12-03 20:00").filter { $0.day == d(2026, 12, 3) }.isEmpty)
    }

    @Test func beforeBoundaryIsPreviousDay() {               // Review Focus 1
        let planned = plan("2026-12-04 03:00")                  // the app day is still 3 December
        #expect(planned.filter { $0.day == d(2026, 12, 3) }.isEmpty)
        let midday = planned.first { $0.id == "reminder-midday-20261204" }
        #expect(midday?.fireAt == fire(2026, 12, 4, 13))
        #expect(planned.contains { $0.id == "reminder-evening-20261205" })
        #expect(!planned.contains { $0.day == d(2026, 12, 6) && $0.kind != .missYou })
    }

    @Test func earlyTimeGoesToNextDate() {                    // Review Focus 1
        var settings = ReminderSettings()
        settings.midday = ReminderTime(hour: 2, minute: 30)
        let planned = plan("2026-12-03 09:00", [:], settings)
        #expect(planned.first { $0.id == "reminder-midday-20261205" }?.fireAt == fire(2026, 12, 6, 2, 30))
        // 3 December's 02:30 is on 4 December, still ahead at 09:00 on the 3rd
        #expect(planned.first { $0.id == "reminder-midday-20261203" }?.fireAt == fire(2026, 12, 4, 2, 30))
    }

    @Test func dstDayKeepsWallClock() {                        // Review Focus 1: Berlin 2026-03-29, 02:00 → 03:00
        let planned = plan("2026-03-29 09:00")
        #expect(planned.first?.fireAt == fire(2026, 3, 29, 13))
    }

    @Test func teenGoalForFutureDays() {
        var days: [DayKey: DayLog] = [:]
        for offset in 1...7 { days[d(2026, 12, 3).adding(days: -offset)] = DayLog(palms: 2, goal: 2) }
        days[d(2026, 12, 3)] = DayLog(palms: 0, goal: 3)
        let evenings = plan("2026-12-03 09:00", days).filter { $0.kind == .evening }
        #expect(evenings.map(\.palmsLeft) == [3, 3, 3])
    }

    @Test func disabledPlansNothing() {
        var settings = ReminderSettings()
        settings.enabled = false
        #expect(plan("2026-12-03 09:00", [:], settings).isEmpty)
    }
}
