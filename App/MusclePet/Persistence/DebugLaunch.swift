import Foundation

/// Launch arguments that put the app into a known state for UI tests and manual checks.
/// They do nothing outside DEBUG builds.
///
/// - `-resetData` — delete the saved data before opening the store
/// - `-skipOnboarding` — mark the first-launch onboarding as done
/// - `-seedStrengthDays N` — on an empty store, log N past strength days
enum DebugLaunch {
    static var resetData: Bool { arguments.contains("-resetData") }

    /// `-resetData` also forgets the settings (haptics, reminders), in the group and outside it.
    static func resetSettings() {
        AppGroup.defaults.removePersistentDomain(forName: AppGroup.id)
        UserDefaults.standard.removeObject(forKey: SettingsModel.hapticsKey)
    }

    @MainActor
    static func apply(to store: ProgressStore) {
        if arguments.contains("-skipOnboarding") { store.completeOnboarding() }
        if let index = arguments.firstIndex(of: "-seedStrengthDays"), index + 1 < arguments.count,
           let count = Int(arguments[index + 1]), store.days().isEmpty {
            store.seedStrengthDays(count)
        }
    }

    private static var arguments: [String] {
        #if DEBUG
        return ProcessInfo.processInfo.arguments
        #else
        return []
        #endif
    }
}
