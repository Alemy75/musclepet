import Foundation
import Testing
@testable import MusclePetCore

struct DayClockTests {
    @Test func boundaryAt4am() {
        let clock = DayClock(calendar: berlinCalendar())
        #expect(clock.dayKey(for: at("2026-12-03 03:59", berlinCalendar())) == d(2026, 12, 2))
        #expect(clock.dayKey(for: at("2026-12-03 04:00", berlinCalendar())) == d(2026, 12, 3))
        #expect(clock.dayKey(for: at("2026-12-03 23:59", berlinCalendar())) == d(2026, 12, 3))
    }

    @Test func springForwardNight() {   // Berlin 2026-03-29: 02:00 → 03:00
        let clock = DayClock(calendar: berlinCalendar())
        #expect(clock.dayKey(for: at("2026-03-29 03:30", berlinCalendar())) == d(2026, 3, 28))
        #expect(clock.dayKey(for: at("2026-03-29 04:00", berlinCalendar())) == d(2026, 3, 29))
    }

    @Test func fallBackNight() {        // Berlin 2026-10-25: 03:00 → 02:00
        let clock = DayClock(calendar: berlinCalendar())
        #expect(clock.dayKey(for: at("2026-10-25 02:30", berlinCalendar())) == d(2026, 10, 24))
        #expect(clock.dayKey(for: at("2026-10-25 04:00", berlinCalendar())) == d(2026, 10, 25))
    }

    @Test func nonGregorianPhoneCalendarStillGivesGregorianDays() {   // final review #2
        for id in [Calendar.Identifier.persian, .buddhist, .japanese] {
            var phoneCalendar = Calendar(identifier: id)
            phoneCalendar.timeZone = TimeZone(identifier: "Europe/Berlin")!
            let clock = DayClock(calendar: phoneCalendar)
            #expect(clock.dayKey(for: at("2026-10-23 12:00", berlinCalendar())) == d(2026, 10, 23))
            #expect(clock.dayKey(for: at("2028-03-01 03:00", berlinCalendar())) == d(2028, 2, 29))
        }
    }

    @Test func dayNumberRoundTrip() {
        #expect(d(2026, 12, 3).number == 20261203)
        #expect(DayKey(number: 20261203) == d(2026, 12, 3))
        #expect(DayKey(number: 20260230) == nil)
        #expect(DayKey(number: 20261301) == nil)
    }

    @Test func dayArithmetic() {
        #expect(d(2026, 3, 1).adding(days: -1) == d(2026, 2, 28))
        #expect(d(2026, 12, 31).adding(days: 1) == d(2027, 1, 1))
        #expect(d(2026, 3, 28).days(to: d(2026, 3, 30)) == 2)
        #expect(d(2026, 3, 30).days(to: d(2026, 3, 28)) == -2)
        #expect(d(2026, 12, 2) < d(2026, 12, 3))
    }
}
