import Foundation

/// The water goal the user chose in the settings (engagement design §6.1), in the shared
/// defaults so the widget sees the same value. `nil` until the user changes it.
enum WaterSettings {
    private static let key = "waterGoal"

    static func goal(defaults: UserDefaults = AppGroup.defaults) -> Int? {
        defaults.object(forKey: key) as? Int
    }

    static func setGoal(_ goal: Int, defaults: UserDefaults = AppGroup.defaults) {
        defaults.set(goal, forKey: key)
    }
}
