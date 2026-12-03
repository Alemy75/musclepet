import Foundation
import MusclePetCore

/// Launch arguments that put the app into a known state for UI tests and manual checks.
/// They do nothing outside DEBUG builds.
///
/// - `-resetData` — delete the saved data before opening the store
/// - `-skipOnboarding` — mark the first-launch onboarding as done
/// - `-seedStrengthDays N` — on an empty store, log N past strength days
/// - `-skipReminderPrompt` — no notification question at the end of onboarding
/// - `-debugToday yyyymmdd` — "today" is that day (12:00) until the debug menu resets it
/// - `-debugUnlockWater` — water opens at any stage
enum DebugLaunch {
    static var resetData: Bool { arguments.contains("-resetData") }
    /// `-skipReminderPrompt`: no notification question after onboarding (UI tests).
    static var skipReminderPrompt: Bool { arguments.contains("-skipReminderPrompt") }

    /// `-resetData` also forgets the settings (haptics, reminders), in the group and outside it.
    static func resetSettings() {
        AppGroup.defaults.removePersistentDomain(forName: AppGroup.id)
        UserDefaults.standard.removeObject(forKey: SettingsModel.hapticsKey)
    }

    /// Runs before the store opens: `-debugToday yyyymmdd` moves "now" to that day at 12:00.
    @MainActor
    static func applyBeforeStore() {
        #if DEBUG
        if arguments.contains("-debugUnlockWater") { DebugTools.setUnlockWater(true) }
        if let index = arguments.firstIndex(of: "-debugToday"), index + 1 < arguments.count,
           let number = Int(arguments[index + 1]), let day = DayKey(number: number) {
            DebugTools.setTimeOffset(DebugTools.offset(toReach: day, from: Date(), calendar: .autoupdatingCurrent))
        }
        #endif
    }

    @MainActor
    static func apply(to store: ProgressStore) {
        #if DEBUG
        if arguments.contains("-skipOnboarding") { store.completeOnboarding() }
        if let index = arguments.firstIndex(of: "-seedStrengthDays"), index + 1 < arguments.count,
           let count = Int(arguments[index + 1]), store.days().isEmpty {
            store.seedStrengthDays(count)
        }
        #endif
    }

    private static var arguments: [String] {
        #if DEBUG
        return ProcessInfo.processInfo.arguments
        #else
        return []
        #endif
    }
}
