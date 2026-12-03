import Foundation

/// Turns a moment in time into the app's "day". The day starts at
/// `boundaryHour` local time (04:00 by default), so a snack at 00:30 still
/// belongs to the previous evening.
public struct DayClock: Sendable {
    public let calendar: Calendar
    public let boundaryHour: Int

    public init(calendar: Calendar, boundaryHour: Int = 4) {
        self.calendar = calendar
        self.boundaryHour = boundaryHour
    }

    public func dayKey(for date: Date) -> DayKey {
        // DayKey is a Gregorian civil date. The phone may use a Persian, Buddhist or
        // Japanese calendar, so take only the time zone from the given calendar.
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        // Read wall-clock components instead of shifting the instant by N hours:
        // a fixed shift lands on the wrong day around daylight-saving changes.
        let c = gregorian.dateComponents([.year, .month, .day, .hour], from: date)
        let calendarDay = DayKey(year: c.year!, month: c.month!, day: c.day!)
        return c.hour! < boundaryHour ? calendarDay.adding(days: -1) : calendarDay
    }
}
