import Foundation
import MusclePetCore
import Observation

/// Settings (design §6.5): the beaver's name, the goal once adult, reminders, haptics.
@MainActor
@Observable
final class SettingsModel {
    nonisolated static let hapticsKey = "hapticsEnabled"

    private let store: ProgressStore
    private let defaults: UserDefaults
    private let reminders: ReminderScheduler?

    /// A valid name is saved as it is typed: a swipe can close the sheet before it disappears.
    var name: String {
        didSet { store.setName(name) }
    }
    private(set) var canEditGoal = false
    private(set) var goal = 4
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
        store.setManualGoal(min(max(goal + delta, config.minGoal), config.maxGoal))
        refreshGoal()
    }

    private func refreshGoal() {
        let profile = store.profile()
        canEditGoal = store.engine.currentStage(days: store.days(), profile: profile) == .adult
        goal = store.engine.goalForNewDay(stage: .adult, goalOverride: profile.goalOverride)
    }
}

/// Russian forms of "palm" for the goal (2–6 in the app, any number here).
enum PalmWords {
    /// "2 ладони в день".
    static func perDay(_ count: Int) -> String {
        Self.count(count) + " " + String(localized: "в день")
    }

    /// "1 ладонь", "2 ладони", "5 ладоней".
    static func count(_ count: Int) -> String {
        let tens = count % 100, ones = count % 10
        let word: String
        if (11...14).contains(tens) {
            word = String(localized: "ладоней")
        } else if ones == 1 {
            word = String(localized: "ладонь")
        } else if (2...4).contains(ones) {
            word = String(localized: "ладони")
        } else {
            word = String(localized: "ладоней")
        }
        return "\(count) \(word)"
    }
}
