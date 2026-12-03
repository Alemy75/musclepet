import Foundation

/// A civil calendar day (year, month, day), independent of any time zone.
/// Every palm entry stores the DayKey it was logged on, so travelling across
/// time zones never moves or duplicates past days.
public struct DayKey: Hashable, Comparable, Codable, Sendable {
    public let year: Int
    public let month: Int
    public let day: Int

    public init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    public static func < (lhs: DayKey, rhs: DayKey) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }
}

extension DayKey {
    /// Gregorian calendar fixed to UTC: civil-date arithmetic must not depend on
    /// daylight-saving transitions of the device time zone.
    private static let civilCalendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    /// Noon of this day in UTC: a safe anchor for day arithmetic.
    private var noon: Date {
        let components = DateComponents(year: year, month: month, day: day, hour: 12)
        return Self.civilCalendar.date(from: components)!
    }

    private init(utcDate: Date) {
        let c = Self.civilCalendar.dateComponents([.year, .month, .day], from: utcDate)
        self.init(year: c.year!, month: c.month!, day: c.day!)
    }

    public func adding(days: Int) -> DayKey {
        DayKey(utcDate: Self.civilCalendar.date(byAdding: .day, value: days, to: noon)!)
    }

    /// Number of days from `self` to `other` (negative if `other` is earlier).
    public func days(to other: DayKey) -> Int {
        Self.civilCalendar.dateComponents([.day], from: noon, to: other.noon).day!
    }
}
