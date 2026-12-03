#if DEBUG
import Foundation
import MusclePetCore
import SwiftData
import UserNotifications

/// What the debug menu does. Compiled into DEBUG builds only.
@MainActor
enum DebugTools {
    nonisolated private static let offsetKey = "debugTimeOffset"
    nonisolated private static let unlockWaterKey = "debugUnlockWater"
    /// Posted after a wipe or "show onboarding" so the root view re-reads the onboarding flag.
    nonisolated static let onboardingChanged = Notification.Name("debugOnboardingChanged")

    // MARK: Time travel

    nonisolated static func timeOffset(defaults: UserDefaults = AppGroup.defaults) -> TimeInterval {
        defaults.double(forKey: offsetKey)
    }

    nonisolated static func setTimeOffset(_ offset: TimeInterval, defaults: UserDefaults = AppGroup.defaults) {
        defaults.set(offset, forKey: offsetKey)
    }

    /// "Now" for the store: the real time moved by the debug offset.
    nonisolated static func now(from date: Date = Date(), defaults: UserDefaults = AppGroup.defaults) -> Date {
        date.addingTimeInterval(timeOffset(defaults: defaults))
    }

    /// The offset that makes "today" `day` at 12:00 (`-debugToday yyyymmdd`).
    nonisolated static func offset(toReach day: DayKey, from now: Date, calendar: Calendar) -> TimeInterval {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        let noon = gregorian.date(from: DateComponents(year: day.year, month: day.month, day: day.day, hour: 12)) ?? now
        return noon.timeIntervalSince(now)
    }

    // MARK: Data

    /// Deletes every record: the app starts over with onboarding.
    static func wipe(_ store: ProgressStore) {
        try? store.context.delete(model: PalmEntry.self)
        try? store.context.delete(model: DayRecord.self)
        try? store.context.delete(model: PetProfileRecord.self)
        try? store.context.save()
        _ = store.profile()                                    // a fresh profile, saved through the store
        NotificationCenter.default.post(name: onboardingChanged, object: nil)
    }

    /// A clean history of `strengthDays` strength days, straight to the home screen.
    static func seed(_ store: ProgressStore, strengthDays: Int) {
        wipe(store)
        store.completeOnboarding()
        store.seedStrengthDays(strengthDays)
        NotificationCenter.default.post(name: onboardingChanged, object: nil)
    }

    // MARK: Water (plan 7)

    /// Water opens at any stage (to try it without growing a teen first).
    nonisolated static func unlockWater(defaults: UserDefaults = AppGroup.defaults) -> Bool {
        defaults.bool(forKey: unlockWaterKey)
    }

    nonisolated static func setUnlockWater(_ unlocked: Bool, defaults: UserDefaults = AppGroup.defaults) {
        defaults.set(unlocked, forKey: unlockWaterKey)
    }

    /// Glasses up to today's water goal.
    static func fillWater(_ store: ProgressStore) {
        let goal = store.days(for: .water)[store.today]?.goal ?? store.waterGoalForNewDay()
        while (store.days(for: .water)[store.today]?.palms ?? 0) < goal, store.log(.water, on: store.today) {}
        NotificationCenter.default.post(name: onboardingChanged, object: nil)   // the home screen re-reads
    }

    static func showOnboarding(_ store: ProgressStore) {
        store.resetOnboardingForDebug()
        NotificationCenter.default.post(name: onboardingChanged, object: nil)
    }

    // MARK: Reminders

    /// The three reminder texts in 5, 10 and 15 seconds, to see them on the lock screen.
    static func scheduleSampleReminders(name: String) async {
        let center = UNUserNotificationCenter.current()
        _ = try? await center.requestAuthorization(options: [.alert, .sound])
        let day = DayKey(year: 2026, month: 1, day: 1)
        let samples: [(ReminderKind, Int)] = [(.midday, 0), (.evening, 2), (.missYou, 0)]
        for (index, (kind, left)) in samples.enumerated() {
            let reminder = PlannedReminder(kind: kind, day: day, fireAt: DateComponents(), palmsLeft: left)
            let content = UNMutableNotificationContent()
            content.body = ReminderTexts.body(reminder, name: name)
            content.sound = .default
            content.userInfo = ["kind": kind.rawValue]
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(5 * (index + 1)), repeats: false)
            try? await center.add(UNNotificationRequest(identifier: "debug-\(kind.rawValue)", content: content, trigger: trigger))
        }
    }
}
#endif
