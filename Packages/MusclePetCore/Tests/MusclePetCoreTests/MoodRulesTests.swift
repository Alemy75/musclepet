import Foundation
import Testing
@testable import MusclePetCore

private let today = d(2026, 12, 3)
private let old = ProfileState(createdDay: d(2026, 1, 1))

private func m(_ days: [DayKey: DayLog], _ p: ProfileState = old, goal: Int = 2) -> Mood {
    ProgressEngine().mood(today: today, days: days, profile: p, todayGoal: goal)
}

struct MoodRulesTests {
    @Test func happyWhenGoalMet() { #expect(m([today: DayLog(palms: 2, goal: 2)]) == .happy) }

    @Test func normalAfterFirstPalm() { #expect(m([today: DayLog(palms: 1, goal: 2)]) == .normal) }

    @Test func belowGoalYesterdayIsNotAMiss() {
        #expect(m([d(2026, 12, 2): DayLog(palms: 1, goal: 2)]) == .normal)
    }

    @Test func lateNightInstall() { #expect(m([:], ProfileState(createdDay: d(2026, 12, 2))) == .normal) }

    @Test func oneMissedDayIsSleepy() { #expect(m([d(2026, 12, 1): DayLog(palms: 2, goal: 2)]) == .sleepy) }

    @Test func twoMissedDaysIsSad() { #expect(m([d(2026, 11, 30): DayLog(palms: 2, goal: 2)]) == .sad) }

    @Test func creationDayIsNotAMiss() { #expect(m([:], ProfileState(createdDay: d(2026, 12, 1))) == .sleepy) }

    @Test func halfYearAwayIsSad() {                       // Review Focus 3
        #expect(m([d(2026, 6, 1): DayLog(palms: 3, goal: 2)]) == .sad)
    }

    @Test func futureDaysDoNotBreakMood() {                // Review Focus 2
        #expect(m([d(2026, 12, 9): DayLog(palms: 2, goal: 2), d(2026, 12, 1): DayLog(palms: 2, goal: 2)]) == .sleepy)
    }
}
