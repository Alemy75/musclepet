import Foundation
import MusclePetCore
import Testing
@testable import MusclePet

struct CalendarMonthTests {
    private func day(_ y: Int, _ m: Int, _ d: Int) -> DayKey { DayKey(year: y, month: m, day: d) }

    private func mark(_ cells: [CalendarCell], _ key: DayKey) -> DayMark? {
        cells.first { $0.day == key }?.mark
    }

    @Test func marksByPalms() {
        let days = [day(2026, 12, 1): DayLog(palms: 2, goal: 2),
                    day(2026, 12, 2): DayLog(palms: 1, goal: 2)]
        let cells = CalendarMonth.cells(year: 2026, month: 12, firstWeekday: 2, today: day(2026, 12, 3), days: days)
        #expect(mark(cells, day(2026, 12, 1)) == .strength)
        #expect(mark(cells, day(2026, 12, 2)) == .partial)
        #expect(mark(cells, day(2026, 12, 3)) == .empty)
        #expect(mark(cells, day(2026, 12, 4)) == .future)
        #expect(cells.first { $0.day == day(2026, 12, 3) }?.isToday == true)
    }

    @Test func leadingBlanksMondayFirst() {
        // 1 December 2026 is a Tuesday
        let monday = CalendarMonth.cells(year: 2026, month: 12, firstWeekday: 2, today: day(2026, 12, 3), days: [:])
        #expect(monday.prefix { $0.day == nil }.count == 1)
        let sunday = CalendarMonth.cells(year: 2026, month: 12, firstWeekday: 1, today: day(2026, 12, 3), days: [:])
        #expect(sunday.prefix { $0.day == nil }.count == 2)
    }

    @Test func todayBeforeBoundary() {                         // Review Focus 5: 03:00 on the 3rd is still the 2nd
        let cells = CalendarMonth.cells(year: 2026, month: 12, firstWeekday: 2, today: day(2026, 12, 2), days: [:])
        #expect(cells.first { $0.day == day(2026, 12, 2) }?.isToday == true)
        #expect(mark(cells, day(2026, 12, 3)) == .future)
        #expect(cells.first { $0.day == day(2026, 12, 3) }?.isToday == false)
    }

    @Test func dstMonthHasAllDays() {                          // Review Focus 5
        let cells = CalendarMonth.cells(year: 2026, month: 3, firstWeekday: 2, today: day(2026, 12, 3), days: [:])
        let dayCells = cells.compactMap(\.day)
        #expect(dayCells.count == 31)
        #expect(Set(dayCells).count == 31)
        #expect(dayCells.first == day(2026, 3, 1) && dayCells.last == day(2026, 3, 31))
    }

    @Test func titleIsGregorianInAnyLocale() {                  // final review #1
        #expect(CalendarMonth.title(year: 2026, month: 12, locale: Locale(identifier: "ru_RU")).hasPrefix("Декабрь"))
        #expect(CalendarMonth.title(year: 2026, month: 12, locale: Locale(identifier: "th_TH")).contains("2026"))
        #expect(CalendarMonth.title(year: 2026, month: 12, locale: Locale(identifier: "fa_IR@calendar=persian")).contains("۲۰۲۶")
                || CalendarMonth.title(year: 2026, month: 12, locale: Locale(identifier: "fa_IR@calendar=persian")).contains("2026"))
    }

    @Test func dayLabelIsGregorianInAnyLocale() {               // final review #1
        #expect(CalendarMonth.dayLabel(DayKey(year: 2026, month: 12, day: 3), locale: Locale(identifier: "ru_RU")) == "3 декабря")
        #expect(!CalendarMonth.dayLabel(DayKey(year: 2026, month: 12, day: 3), locale: Locale(identifier: "fa_IR@calendar=persian")).contains("۱۲"))
    }

    @Test func zeroPalmDayIsEmpty() {
        let days = [day(2026, 12, 1): DayLog(palms: 0, goal: 2)]
        let cells = CalendarMonth.cells(year: 2026, month: 12, firstWeekday: 2, today: day(2026, 12, 3), days: days)
        #expect(mark(cells, day(2026, 12, 1)) == .empty)
    }
}
