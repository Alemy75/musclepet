import MusclePetCore
import SwiftData
import SwiftUI

@main
struct MusclePetApp: App {
    private let container: ModelContainer
    private let store: ProgressStore
    @State private var model: HomeModel

    init() {
        if DebugLaunch.resetData {
            ProgressStore.deletePersistentStore()
        }
        let container: ModelContainer
        let isFallback: Bool
        do {
            container = try ProgressStore.makeContainer(inMemory: false)
            isFallback = false
        } catch {
            // Never crash on launch, but never lose data silently either: log it, and the
            // home screen tells the user that logging won't be saved right now.
            ProgressStore.log.fault("store failed to open: \(String(describing: error), privacy: .public)")
            container = try! ProgressStore.makeContainer(inMemory: true)
            isFallback = true
        }
        let store = ProgressStore(context: container.mainContext, clock: ProgressStore.systemClock(),
                                  isFallback: isFallback)
        DebugLaunch.apply(to: store)
        self.container = container
        self.store = store
        _model = State(initialValue: HomeModel(store: store))
    }

    var body: some Scene {
        WindowGroup {
            RootView(store: store, home: model)
        }
    }
}
