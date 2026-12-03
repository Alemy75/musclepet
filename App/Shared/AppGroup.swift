import Foundation

/// The App Group the app and the widget share (design §9.1): the store, the widget's state
/// file and the settings both of them read.
enum AppGroup {
    static let id = "group.app.musclepet"

    /// The shared container, or `nil` when the build was signed without the group.
    static var containerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: id)
    }

    /// Settings shared with the widget. Without the group they stay in the app's own defaults.
    /// UserDefaults is thread-safe; the SDK just does not mark it Sendable yet.
    nonisolated(unsafe) static let defaults: UserDefaults = UserDefaults(suiteName: id) ?? .standard

    /// Settings saved before the App Group existed (plans 2–3) move into it once.
    /// A value already in the group is never overwritten.
    static func adoptStandardValues(from standard: UserDefaults, to group: UserDefaults, keys: [String]) {
        for key in keys where group.object(forKey: key) == nil {
            if let value = standard.object(forKey: key) { group.set(value, forKey: key) }
        }
    }
}
