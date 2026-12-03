import Foundation
import MusclePetCore
import Observation

/// Settings (design §6.5): the beaver's name, the goal once adult, reminders, haptics.
@MainActor
@Observable
final class SettingsModel {
    nonisolated static let hapticsKey = "hapticsEnabled"

    let store: ProgressStore
    private let defaults: UserDefaults
    private let reminders: ReminderScheduler?

    /// A valid name is saved as it is typed: a swipe can close the sheet before it disappears.
    var name: String {
        didSet { store.setName(name) }
    }
    private(set) var canEditGoal = false
    private(set) var goal = 4
    /// The goal was changed here: it applies from the next day, and the screen says so.
    private(set) var goalChanged = false
    /// The name in the field is over 20 characters, so it is not saved; the screen says why.
    var nameTooLong: Bool { name.trimmingCharacters(in: .whitespacesAndNewlines).count > 20 }
    var hapticsEnabled: Bool {
        didSet { defaults.set(hapticsEnabled, forKey: Self.hapticsKey) }
    }
    var remindersEnabled: Bool { didSet { saveReminders() } }
    var midday: ReminderTime { didSet { saveReminders() } }
    var evening: ReminderTime { didSet { saveReminders() } }
    /// Notifications are off for the app in the iPhone settings: the screen says where to turn them on.
    private(set) var notificationsDenied = false
    /// The reminder update started by the last settings change (tests wait for it).
    @ObservationIgnored private(set) var pendingUpdate: Task<Void, Never>?

    init(store: ProgressStore, defaults: UserDefaults = AppGroup.defaults, reminders: ReminderScheduler? = nil) {
        self.store = store
        self.defaults = defaults
        self.reminders = reminders
        self.name = store.name
        self.hapticsEnabled = defaults.object(forKey: Self.hapticsKey) as? Bool ?? true
        let saved = ReminderSettingsStore(defaults: defaults).load()
        self.remindersEnabled = saved.enabled
        self.midday = saved.midday
        self.evening = saved.evening
        refreshGoal()
    }

    func refreshPermission() async {
        notificationsDenied = await reminders?.notificationsDenied() ?? false
    }

    private func saveReminders() {
        ReminderSettingsStore(defaults: defaults)
            .save(ReminderSettings(enabled: remindersEnabled, midday: midday, evening: evening))
        guard let reminders else { return }
        let enabled = remindersEnabled
        pendingUpdate = Task {
            // turning reminders on is the moment to ask, if the system never asked yet
            if enabled { await reminders.requestPermissionIfNeeded() }
            await reminders.reschedule()
            await refreshPermission()
        }
    }

    /// Saves a valid name; an invalid one (empty, too long) is replaced by the saved name.
    func saveName() {
        store.setName(name)
        name = store.name
    }

    /// Adults only; the goal stays within 2…6.
    func changeGoal(by delta: Int) {
        guard canEditGoal else { return }
        let config = store.engine.config
        let before = goal
        store.setManualGoal(min(max(goal + delta, config.minGoal), config.maxGoal))
        refreshGoal()
        if goal != before { goalChanged = true }
    }

    private func refreshGoal() {
        let profile = store.profile()
        // the stage the user has seen: no goal stepper before the adult evolution was shown
        canEditGoal = profile.highestStage == .adult
        goal = store.engine.goalForNewDay(stage: .adult, goalOverride: profile.goalOverride)
    }
}

/// Russian forms of "palm". The forms (1 ладонь, 2 ладони, 5 ладоней) are plural variations
/// in Localizable.xcstrings, so another language brings its own rules.
enum PalmWords {
    /// "2 ладони в день".
    static func perDay(_ count: Int) -> String {
        String(localized: "\(count) ладонь в день")
    }

    /// "1 ладонь", "2 ладони", "5 ладоней".
    static func count(_ count: Int) -> String {
        String(localized: "\(count) ладонь")
    }
}
