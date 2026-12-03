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

    /// "Декабрь 2026 г.": the month the grid shows, in the locale's language. Always the Gregorian
    /// month, whatever calendar the phone uses, because the grid and the stored days are Gregorian.
    static func title(year: Int, month: Int, locale: Locale) -> String {
        let text = noon(DayKey(year: year, month: month, day: 1)).formatted(style(locale).month(.wide).year())
        return text.prefix(1).uppercased(with: locale) + text.dropFirst()
    }

    /// "3 декабря": the VoiceOver name of a day cell, Gregorian like the grid.
    static func dayLabel(_ day: DayKey, locale: Locale) -> String {
        noon(day).formatted(style(locale).day().month(.wide))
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
