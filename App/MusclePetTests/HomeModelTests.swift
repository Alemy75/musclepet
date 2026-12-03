import Foundation
import MusclePetCore
import Testing
@testable import MusclePet

@MainActor
struct HomeModelTests {
    private func model(at time: String = "2026-12-03 12:00") -> (HomeModel, ProgressStore, TestClock) {
        let clock = TestClock(at(time))
        let store = berlinStore(clock)
        let model = HomeModel(store: store)
        model.onAppear()
        return (model, store, clock)
    }

    /// Six strength days Nov 1–6 logged straight into the store (no evolution shown).
    private func withSixStrengthDays(_ store: ProgressStore, _ clock: TestClock) {
        for day in 1...6 {
            clock.now = at("2026-11-0\(day) 12:00")
            log(store, 2)
        }
    }

    @Test func addPalmTodayTriggersEat() {
        let (model, _, _) = model()
        model.addPalm()
        #expect(model.selectedPalms == 1)
        #expect(model.trigger?.animation == .eat)
        #expect(model.undoVisible)
    }

    @Test func reachingGoalTriggersCelebrate() {
        let (model, _, _) = model()
        model.addPalm()
        model.addPalm()
        #expect(model.trigger?.animation == .celebrate)
        #expect(model.mood == .happy)
    }

    @Test func seventhStrengthDayEvolves() {
        let clock = TestClock(at("2026-11-01 12:00"))
        let store = berlinStore(clock)
        withSixStrengthDays(store, clock)
        clock.now = at("2026-11-07 12:00")
        let model = HomeModel(store: store)
        model.onAppear()
        #expect(model.displayStage == .baby)
        model.addPalm()
        model.addPalm()
        #expect(model.trigger?.animation == .evolve(to: .teen))
        #expect(model.displayStage == .teen)
    }

    @Test func pendingEvolutionPlaysOnAppear() {
        let clock = TestClock(at("2026-11-01 12:00"))
        let store = berlinStore(clock)
        withSixStrengthDays(store, clock)
        clock.now = at("2026-11-07 12:00")
        log(store, 2)                                    // the 7th strength day, logged while the screen was away
        clock.now = at("2026-11-08 09:00")
        let model = HomeModel(store: store)
        #expect(model.displayStage == .baby)
        #expect(store.snapshot().stage == .teen)
        model.onAppear()
        #expect(model.trigger?.animation == .evolve(to: .teen))
        #expect(model.displayStage == .teen)
    }

    @Test func yesterdayLogging() {
        let (model, store, _) = model()
        model.select(.yesterday)
        model.addPalm()
        #expect(store.days()[store.today.adding(days: -1)]?.palms == 1)
        #expect(model.selectedPalms == 1)
        #expect(model.trigger?.animation == .eat)
    }

    @Test func activationReturnsToToday() {              // final review #2
        let (model, _, _) = model()
        model.select(.yesterday)
        model.onAppear()                                 // back from the background at lunch
        #expect(model.dayChoice == .today)
    }

    @Test func capDisablesButton() {                     // Review Focus 4
        let (model, _, _) = model()
        for _ in 0..<10 { model.addPalm() }
        #expect(model.selectedPalms == 10)
        #expect(!model.canLog)
    }

    @Test func undoRemovesAndHidesButton() {
        let (model, _, _) = model()
        model.addPalm()
        model.undo()
        #expect(model.selectedPalms == 0)
        #expect(!model.undoVisible)
        #expect(!model.canUndo)
    }
}
