import Foundation
import MusclePetCore
import Observation

/// Settings (design §6.5): the beaver's name, the goal once adult, haptics.
/// Reminders arrive in plan 4.
@MainActor
@Observable
final class SettingsModel {
    nonisolated static let hapticsKey = "hapticsEnabled"

    private let store: ProgressStore
    private let defaults: UserDefaults

    /// A valid name is saved as it is typed: a swipe can close the sheet before it disappears.
    var name: String {
        didSet { store.setName(name) }
    }
    private(set) var canEditGoal = false
    private(set) var goal = 4
    var hapticsEnabled: Bool {
        didSet { defaults.set(hapticsEnabled, forKey: Self.hapticsKey) }
    }

    init(store: ProgressStore, defaults: UserDefaults = AppGroup.defaults) {
        self.store = store
        self.defaults = defaults
        self.name = store.name
        self.hapticsEnabled = defaults.object(forKey: Self.hapticsKey) as? Bool ?? true
        refreshGoal()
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
    static func perDay(_ count: Int) -> String {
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
        return "\(count) \(word) " + String(localized: "в день")
    }
}
