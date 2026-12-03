import Foundation
import MusclePetCore
import WidgetKit

extension WidgetState {
    /// The widget's state from the store as it is now.
    @MainActor
    static func make(store: ProgressStore) -> WidgetState {
        make(name: store.name, today: store.today, days: store.days(), profile: store.profile(),
             engine: store.engine, clock: store.clock,
             water: store.isUnlocked(.water) ? store.days(for: .water) : nil,
             newWaterGoal: store.waterGoalForNewDay())
    }
}

/// Hands the current state to the widget: after every save and when the app comes back.
@MainActor
enum WidgetBridge {
    static func update(from store: ProgressStore) {
        guard let directory = AppGroup.containerURL else { return }      // built without the group: no widget data
        do {
            try WidgetStateFile(directory: directory).write(WidgetState.make(store: store))
        } catch {
            ProgressStore.log.error("widget state not written: \(String(describing: error), privacy: .public)")
            return
        }
        WidgetCenter.shared.reloadAllTimelines()
    }
}
