import Foundation
import MusclePetCore

/// What a calendar day shows (design §6.4). There is no "failed" day.
enum DayMark: Equatable {
    case strength      // the day's goal was reached
    case partial       // some palms, below the goal
    case empty         // no palms (including a day opened without logging)
    case future        // after today
}

struct CalendarCell: Equatable {
    /// `nil` for the blank cells before the 1st.
    let day: DayKey?
    let mark: DayMark
    let isToday: Bool
}

/// Builds a month grid. Pure: civil dates only, so time zones and daylight saving cannot
/// add or drop a day.
enum CalendarMonth {
    private static let civil: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    /// - Parameter firstWeekday: 1 = Sunday … 7 = Saturday (as `Calendar.firstWeekday`).
    static func cells(year: Int, month: Int, firstWeekday: Int, today: DayKey, days: [DayKey: DayLog]) -> [CalendarCell] {
        guard let first = civil.date(from: DateComponents(year: year, month: month, day: 1, hour: 12)),
              let range = civil.range(of: .day, in: .month, for: first) else { return [] }
        let weekdayOfFirst = civil.component(.weekday, from: first)
        let blanks = (weekdayOfFirst - firstWeekday + 7) % 7
        var cells = Array(repeating: CalendarCell(day: nil, mark: .empty, isToday: false), count: blanks)
        for number in range {
            let day = DayKey(year: year, month: month, day: number)
            cells.append(CalendarCell(day: day, mark: mark(day, today: today, days: days), isToday: day == today))
        }
        return cells
    }

    /// "Декабрь 2026": the month the grid shows, in the locale's language. Always the Gregorian
    /// month, whatever calendar the phone uses, because the grid and the stored days are Gregorian.
    /// The month and the year are formatted apart, so Russian gets no "г." after the year.
    static func title(year: Int, month: Int, locale: Locale) -> String {
        let name = noon(DayKey(year: year, month: month, day: 1)).formatted(style(locale).month(.wide))
        let number = year.formatted(.number.grouping(.never).locale(locale))
        return name.prefix(1).uppercased(with: locale) + name.dropFirst() + " " + number
    }

    /// "3 декабря" or "3 декабря, сегодня": the VoiceOver name of a day cell, Gregorian like the grid.
    static func dayLabel(_ day: DayKey, isToday: Bool = false, locale: Locale) -> String {
        let date = noon(day).formatted(style(locale).day().month(.wide))
        return isToday ? date + ", " + String(localized: "сегодня") : date
    }

    /// "Пн … Вс": short weekday names starting at `firstWeekday` (1 = Sunday). Two letters,
    /// because the one-letter Russian names repeat (П В С Ч П С В).
    static func weekdaySymbols(locale: Locale, firstWeekday: Int) -> [String] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = locale
        let symbols = calendar.shortStandaloneWeekdaySymbols
        let start = min(max(firstWeekday, 1), 7) - 1
        return Array(symbols[start...] + symbols[..<start])
    }

    private static func noon(_ day: DayKey) -> Date {
        civil.date(from: DateComponents(year: day.year, month: day.month, day: day.day, hour: 12)) ?? Date()
    }

    private static func style(_ locale: Locale) -> Date.FormatStyle {
        Date.FormatStyle(locale: locale, calendar: civil, timeZone: civil.timeZone)
    }

    private static func mark(_ day: DayKey, today: DayKey, days: [DayKey: DayLog]) -> DayMark {
        if day > today { return .future }
        guard let log = days[day], log.palms > 0 else { return .empty }
        return log.palms >= log.goal ? .strength : .partial
    }
}
