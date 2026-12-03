import MusclePetCore
import SwiftData
import SwiftUI

@main
struct MusclePetApp: App {
    private let container: ModelContainer
    @State private var model: HomeModel

    init() {
        if ProcessInfo.processInfo.arguments.contains("-resetData") {
            ProgressStore.deletePersistentStore()
        }
        // Fall back to memory rather than crash if the store cannot be opened.
        let container = (try? ProgressStore.makeContainer(inMemory: false))
            ?? (try! ProgressStore.makeContainer(inMemory: true))
        let store = ProgressStore(context: container.mainContext, clock: DayClock(calendar: .current))
        self.container = container
        _model = State(initialValue: HomeModel(store: store))
    }

    var body: some Scene {
        WindowGroup {
            HomeView(model: model)
        }
    }
}
