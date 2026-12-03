import Foundation
import MusclePetCore
import Testing
@testable import MusclePet

@MainActor
struct SettingsModelTests {
    private func freshDefaults() -> UserDefaults {
        let name = "settings-tests-\(UUID().uuidString)"
        return UserDefaults(suiteName: name)!
    }

    private func adultStore() -> ProgressStore {
        let store = berlinStore(TestClock(at("2026-12-03 12:00")))
        store.seedStrengthDays(30)
        store.markShown(.evolved(to: .teen))
        store.markShown(.evolved(to: .adult))
        return store
    }

    @Test func goalLockedBeforeAdult() {
        let store = berlinStore(TestClock(at("2026-12-03 12:00")))
        let model = SettingsModel(store: store, defaults: freshDefaults())
        #expect(!model.canEditGoal)
        model.changeGoal(by: 1)
        #expect(store.profile().goalOverride == nil)
    }

    @Test func goalStepsWithinRange() {
        let store = adultStore()
        let model = SettingsModel(store: store, defaults: freshDefaults())
        #expect(model.canEditGoal)
        #expect(model.goal == 4)
        model.changeGoal(by: 1)
        model.changeGoal(by: 1)
        model.changeGoal(by: 1)
        #expect(model.goal == 6)
        for _ in 0..<6 { model.changeGoal(by: -1) }
        #expect(model.goal == 2)
        #expect(store.profile().goalOverride == 2)
    }

    @Test func emptyNameKeepsOld() {
        let store = berlinStore(TestClock(at("2026-12-03 12:00")))
        let model = SettingsModel(store: store, defaults: freshDefaults())
        model.name = "   "
        model.saveName()
        #expect(store.name == "Бобби")
        #expect(model.name == "Бобби")
        model.name = " Пончик "
        model.saveName()
        #expect(store.name == "Пончик")
    }

    @Test func validNameSavedAsTyped() {                       // final review #10: swipe-dismiss order
        let store = berlinStore(TestClock(at("2026-12-03 12:00")))
        let model = SettingsModel(store: store, defaults: freshDefaults())
        model.name = "Пончик"
        #expect(store.name == "Пончик")                           // no saveName: the sheet may close first
        model.name = ""
        #expect(store.name == "Пончик")                           // an empty field never wipes the name
    }

    @Test func hapticsDefaultOn() {
        let defaults = freshDefaults()
        let model = SettingsModel(store: berlinStore(TestClock(at("2026-12-03 12:00"))), defaults: defaults)
        #expect(model.hapticsEnabled)
        model.hapticsEnabled = false
        #expect(defaults.bool(forKey: SettingsModel.hapticsKey) == false)
        #expect(!SettingsModel(store: berlinStore(TestClock(at("2026-12-03 12:00"))), defaults: defaults).hapticsEnabled)
    }

    @Test func palmPlurals() {
        #expect(PalmWords.perDay(2) == "2 ладони в день")
        #expect(PalmWords.perDay(5) == "5 ладоней в день")
    }
}
