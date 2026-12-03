import Foundation

/// A wall-clock time of day for a reminder.
public struct ReminderTime: Sendable, Equatable, Codable {
    public var hour: Int
    public var minute: Int

    public init(hour: Int, minute: Int) {
        self.hour = hour
        self.minute = minute
    }
}

/// What the user chose in the settings (design §6.5, §7).
public struct ReminderSettings: Sendable, Equatable, Codable {
    public var enabled: Bool
    public var midday: ReminderTime
    public var evening: ReminderTime

    public init(enabled: Bool = true,
                midday: ReminderTime = ReminderTime(hour: 13, minute: 0),
                evening: ReminderTime = ReminderTime(hour: 19, minute: 0)) {
        self.enabled = enabled
        self.midday = midday
        self.evening = evening
    }
}

public enum ReminderKind: String, Sendable, Codable, CaseIterable {
    /// No palm yet today.
    case midday
    /// The goal is not reached yet.
    case evening
    /// One last gentle note a week after the app was last opened.
    case missYou
}

/// One notification to schedule. `fireAt` is a Gregorian date and time without a time zone,
/// so it fires by the phone's clock wherever the phone is.
public struct PlannedReminder: Sendable, Equatable {
    public let kind: ReminderKind
    /// The app day the reminder is about.
    public let day: DayKey
    public let fireAt: DateComponents
    /// Palms still missing for the goal (evening reminders), otherwise 0.
    public let palmsLeft: Int

    public init(kind: ReminderKind, day: DayKey, fireAt: DateComponents, palmsLeft: Int) {
        self.kind = kind
        self.day = day
        self.fireAt = fireAt
        self.palmsLeft = palmsLeft
    }

    public var id: String { "reminder-\(kind.rawValue)-\(day.number)" }
}

extension ProgressEngine {
    /// Days planned ahead, today included. Without a new open the reminders then stop (design §7).
    public static let reminderDays = 3
    /// The "miss you" note comes this many days after the last open.
    public static let missYouAfterDays = 7

    /// The reminders to schedule now (design §7). They are planned ahead because the app cannot
    /// check "0 palms" when a notification fires, and re-planned on every open and every log.
    public func reminders(now: Date, clock: DayClock, days: [DayKey: DayLog], profile: ProfileState,
                          settings: ReminderSettings) -> [PlannedReminder] {
        guard settings.enabled else { return [] }
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = clock.calendar.timeZone
        let today = clock.dayKey(for: now)
        let todayGoal = days[today]?.goal ?? goalForDay(today, today: today, days: days, profile: profile)
        let newDayGoal = goalForNewDay(stage: currentStage(days: days, profile: profile), goalOverride: profile.goalOverride)

        // An app day runs until the boundary (04:00), so an earlier time is on the next date.
        func fireAt(_ day: DayKey, _ time: ReminderTime) -> DateComponents {
            let date = time.hour < clock.boundaryHour ? day.adding(days: 1) : day
            return DateComponents(year: date.year, month: date.month, day: date.day, hour: time.hour, minute: time.minute)
        }
        func isAhead(_ components: DateComponents) -> Bool {
            guard let date = gregorian.date(from: components) else { return false }
            return date > now
        }

        var planned: [PlannedReminder] = []
        for offset in 0..<Self.reminderDays {
            let day = today.adding(days: offset)
            let palms = offset == 0 ? days[today]?.palms ?? 0 : 0
            let goal = offset == 0 ? todayGoal : newDayGoal
            let midday = fireAt(day, settings.midday)
            if palms == 0, isAhead(midday) {
                planned.append(PlannedReminder(kind: .midday, day: day, fireAt: midday, palmsLeft: 0))
            }
            let evening = fireAt(day, settings.evening)
            if palms < goal, isAhead(evening) {
                planned.append(PlannedReminder(kind: .evening, day: day, fireAt: evening, palmsLeft: goal - palms))
            }
        }
        let quietDay = today.adding(days: Self.missYouAfterDays)
        let missYou = fireAt(quietDay, settings.midday)
        if isAhead(missYou) {
            planned.append(PlannedReminder(kind: .missYou, day: quietDay, fireAt: missYou, palmsLeft: 0))
        }
        return planned
    }
}
