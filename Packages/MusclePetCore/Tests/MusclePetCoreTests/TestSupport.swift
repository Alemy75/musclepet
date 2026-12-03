import Foundation
@testable import MusclePetCore

func berlinCalendar() -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Berlin")!
    return calendar
}

/// Parses a local wall-clock time like "2026-12-03 03:59" in the calendar's time zone.
func at(_ s: String, _ cal: Calendar) -> Date {
    let formatter = DateFormatter()
    formatter.calendar = cal
    formatter.timeZone = cal.timeZone
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.dateFormat = "yyyy-MM-dd HH:mm"
    return formatter.date(from: s)!
}

func d(_ y: Int, _ m: Int, _ day: Int) -> DayKey {
    DayKey(year: y, month: m, day: day)
}
