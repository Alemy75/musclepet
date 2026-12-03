import Foundation
import MusclePetCore

/// Reminder settings in the shared defaults (design §9.2).
struct ReminderSettingsStore {
    private static let key = "reminderSettings"
    let defaults: UserDefaults

    func load() -> ReminderSettings {
        guard let data = defaults.data(forKey: Self.key),
              let settings = try? JSONDecoder().decode(ReminderSettings.self, from: data) else { return ReminderSettings() }
        return settings
    }

    func save(_ settings: ReminderSettings) {
        if let data = try? JSONEncoder().encode(settings) { defaults.set(data, forKey: Self.key) }
    }
}
