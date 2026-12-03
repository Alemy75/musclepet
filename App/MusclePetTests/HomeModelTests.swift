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

    /// Logs the day's whole goal on `count` consecutive days starting at `start` (noon, Berlin).
    private func logGoalDays(_ store: ProgressStore, _ clock: TestClock, from start: String, count: Int) {
        let first = at("\(start) 12:00")
        for i in 0..<count {
            clock.now = first.addingTimeInterval(Double(i) * 86_400)
            store.ensureDayRecord(for: store.today)
            log(store, store.days()[store.today]!.goal)
        }
    }

    // MARK: Logging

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

    @Test func yesterdayLogging() {
        let (model, store, _) = model()
        model.select(.yesterday)
        model.addPalm()
        #expect(store.days()[store.today.adding(days: -1)]?.palms == 1)
        #expect(model.selectedPalms == 1)
        #expect(model.trigger?.animation == .eat)
    }

    @Test func capDisablesButton() {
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

    @Test func activationReturnsToToday() {
        let (model, _, _) = model()
        model.select(.yesterday)
        model.onAppear()
        #expect(model.dayChoice == .today)
    }

    @Test func logCountOnlyOnSuccess() {
        let (model, _, _) = model()
        model.select(.yesterday)
        model.select(.today)
        #expect(model.logCount == 0)
        model.addPalm()
        #expect(model.logCount == 1)
        for _ in 0..<10 { model.addPalm() }
        #expect(model.logCount == 10)                     // the 11th palm is refused and does not count
    }

    @Test func firstFrameIsReal() {
        let store = berlinStore(TestClock(at("2026-12-03 12:00")))
        let model = HomeModel(store: store)                // no onAppear yet
        #expect(model.name == "Бобби")
        #expect(model.selectedGoal == 2)
    }

    @Test func nextBoundaryIs4am() {
        let (late, _, _) = model(at: "2026-12-03 23:00")
        #expect(late.nextDayBoundary() == at("2026-12-04 04:00"))
        let (night, _, _) = model(at: "2026-12-04 03:00")
        #expect(night.nextDayBoundary() == at("2026-12-04 04:00"))
    }

    @Test func nextBoundaryOnBuddhistPhoneCalendar() {           // final review #1
        var buddhist = Calendar(identifier: .buddhist)
        buddhist.timeZone = TimeZone(identifier: "Europe/Berlin")!
        let clock = TestClock(at("2026-12-03 23:00"))
        let store = ProgressStore.inMemory(clock: DayClock(calendar: buddhist), now: { clock.now })
        #expect(HomeModel(store: store).nextDayBoundary() == at("2026-12-04 04:00"))
    }

    @Test func refreshLoopSurvivesTimeZoneChange() async {       // plan 3 review: re-arm after an early wake
        let (model, _, clock) = model(at: "2026-12-03 23:00")
        var waits: [Duration] = []
        await model.dayRefreshLoop { wait in
            waits.append(wait)
            switch waits.count {
            case 1: clock.now = at("2026-12-04 02:00")          // woke early: a time-zone change moved the deadline
            case 2: clock.now = at("2026-12-04 04:00").addingTimeInterval(1)
            default: throw CancellationError()
            }
        }
        #expect(waits.count == 3)
        #expect(waits[0] == .seconds(5 * 3600 + 1))             // 23:00 → 04:00, plus a second
        #expect(waits[1] == .seconds(2 * 3600 + 1))             // re-armed from 02:00, not given up
        #expect(model.today == DayKey(year: 2026, month: 12, day: 4))
    }

    @Test func noDelayForPendingEvolutionAtOpen() {               // plan 3 review: "сразу" at open
        let clock = TestClock(at("2026-11-01 12:00"))
        let store = berlinStore(clock)
        logGoalDays(store, clock, from: "2026-11-01", count: 7)
        clock.now = at("2026-11-08 09:00")
        let model = HomeModel(store: store)
        model.onAppear()
        #expect(model.evolution != nil)
        #expect(model.presentationDelay == .zero)
    }

    @Test func delayAfterCelebrate() {
        let clock = TestClock(at("2026-11-01 12:00"))
        let store = berlinStore(clock)
        logGoalDays(store, clock, from: "2026-11-01", count: 6)
        clock.now = at("2026-11-07 12:00")
        let model = HomeModel(store: store)
        model.onAppear()
        model.addPalm()
        model.addPalm()
        #expect(model.evolution != nil)
        #expect(model.presentationDelay == .milliseconds(800))
    }

    @Test func ceilingWaitsForCelebrate() {                       // plan 3 review: the sheet covered the celebration
        let clock = TestClock(at("2026-01-01 12:00"))
        let store = berlinStore(clock)
        logGoalDays(store, clock, from: "2026-01-01", count: 32)
        store.markShown(.evolved(to: .teen))
        store.markShown(.evolved(to: .adult))
        clock.now = at("2026-02-02 12:00")
        let model = HomeModel(store: store)
        model.onAppear()
        #expect(!model.askingCeiling)
        for _ in 0..<4 { model.addPalm() }                        // the third strength day at 4
        #expect(model.askingCeiling)
        #expect(model.presentationDelay == .milliseconds(800))
    }

    // MARK: Water (plan 7)

    /// A teen (water open) at noon on 3 December, with its own water settings.
    private func teenModel() -> (HomeModel, ProgressStore) {
        let store = berlinStore(TestClock(at("2026-12-03 12:00")))
        store.markShown(.evolved(to: .teen))
        let model = HomeModel(store: store, defaults: freshDefaults())
        model.onAppear()
        return (model, store)
    }

    @Test func waterHiddenUntilTeenShown() {                     // Review Focus 2
        let clock = TestClock(at("2026-11-01 12:00"))
        let store = berlinStore(clock)
        logGoalDays(store, clock, from: "2026-11-01", count: 6)
        clock.now = at("2026-11-07 12:00")
        let model = HomeModel(store: store, defaults: freshDefaults())
        model.onAppear()
        model.addPalm()
        model.addPalm()                                         // the 7th strength day: teen, not shown yet
        #expect(model.evolution != nil)
        #expect(!model.waterUnlocked)
        model.finishEvolution()
        #expect(model.waterUnlocked)
        #expect(model.selectedWaterGoal == 6)
    }

    @Test func addGlassCountsAndStops() {
        let (model, _) = teenModel()
        for _ in 0..<16 { model.addGlass() }
        #expect(model.selectedGlasses == 15)
        #expect(model.glassCount == 15)
        #expect(!model.canLogWater)
    }

    @Test func mixedUndo() {                                       // Review Focus 4
        let (model, store) = teenModel()
        model.addPalm()
        model.addGlass()
        model.addPalm()
        model.undo()                                            // the last action was a palm
        #expect(model.selectedPalms == 1)
        #expect(model.selectedGlasses == 1)
        model.undo()                                            // then the glass
        #expect(model.selectedGlasses == 0)
        #expect(model.selectedPalms == 1)
        model.undoGlass()                                       // nothing left to remove
        #expect(store.days(for: .water)[store.today]?.palms ?? 0 == 0)
        #expect(!model.canUndoWater)
    }

    @Test func everyUndoHidesTheButton() {                       // final review: a stale "Отменить" removed breakfast
        let (model, _) = teenModel()
        model.addPalm()
        #expect(model.undoVisible)
        model.undoPalm()                                         // long press on the palms / VoiceOver action
        #expect(!model.undoVisible)
        model.addGlass()
        #expect(model.undoVisible)
        model.undoGlass()                                        // long press on the glasses / VoiceOver action
        #expect(!model.undoVisible)
    }

    @Test func waterNeverCelebrates() {
        let (model, _) = teenModel()
        let mood = model.mood
        for _ in 0..<6 { model.addGlass() }
        #expect(model.trigger == nil)
        #expect(model.mood == mood)
        #expect(model.logCount == 0)
    }

    @Test func barrelFollowsTodaysWater() {
        let (model, _) = teenModel()
        #expect(model.barrelLevel == 0)
        for _ in 0..<3 { model.addGlass() }
        #expect(model.barrelLevel == 0.5)
        for _ in 0..<5 { model.addGlass() }
        #expect(model.barrelLevel == 1)                         // over the goal stays full, never overflows
    }

    @Test func teenEvolutionAnnouncesWater() {
        #expect(EvolutionMoment(from: .baby, to: .teen, nextGoal: 3).newGoals == [.water])
        #expect(EvolutionMoment(from: .teen, to: .adult, nextGoal: 4).newGoals == [])
        #expect(EvolutionMoment(from: .baby, to: .adult, nextGoal: 4).newGoals == [.water])
    }

    @Test func waterPerDayWords() {
        #expect(WaterWords.perDay(4) == "4 стакана в день")
        #expect(WaterWords.perDay(6) == "6 стаканов в день")
        #expect(WaterWords.perDay(1) == "1 стакан в день")
    }

    // MARK: Evolution and the ceiling question

    @Test func goalThenEvolution() {
        let clock = TestClock(at("2026-11-01 12:00"))
        let store = berlinStore(clock)
        logGoalDays(store, clock, from: "2026-11-01", count: 6)
        clock.now = at("2026-11-07 12:00")
        let model = HomeModel(store: store)
        model.onAppear()
        model.addPalm()
        model.addPalm()
        #expect(model.trigger?.animation == .celebrate)
        #expect(model.evolution == EvolutionMoment(from: .baby, to: .teen, nextGoal: 3))
        #expect(model.displayStage == .baby)
        model.finishEvolution()
        #expect(model.displayStage == .teen)
        #expect(model.evolution == nil)
    }

    @Test func backfilledEvolutionOpensDirectly() {              // Review Focus 1
        let clock = TestClock(at("2026-11-01 12:00"))
        let store = berlinStore(clock)
        logGoalDays(store, clock, from: "2026-11-01", count: 7)
        clock.now = at("2026-11-08 09:00")
        let model = HomeModel(store: store)
        model.onAppear()
        #expect(model.evolution == EvolutionMoment(from: .baby, to: .teen, nextGoal: 3))
        #expect(model.trigger?.animation != .celebrate)
    }

    @Test func twoEvolutionsAtOnce() {                           // Review Focus 2
        let clock = TestClock(at("2026-01-01 12:00"))
        let store = berlinStore(clock)
        logGoalDays(store, clock, from: "2026-01-01", count: 30)
        clock.now = at("2026-01-31 12:00")
        let model = HomeModel(store: store)
        model.onAppear()
        #expect(model.evolution == EvolutionMoment(from: .baby, to: .adult, nextGoal: 4))
        model.finishEvolution()
        #expect(store.profile().shownEvents.isSuperset(of: [.evolvedToTeen, .evolvedToAdult]))
        #expect(model.displayStage == .adult)
    }

    @Test func evolutionBeforeCeiling() {                        // Review Focus 3
        let (model, _) = adultReadyForCeilingWithEvolutionPending()
        #expect(model.evolution != nil)
        #expect(!model.askingCeiling)
        model.finishEvolution()
        #expect(model.askingCeiling)
        #expect(model.currentGoalForQuestion == 4)
    }

    @Test func ceilingAnswerLowersTomorrowsGoal() {
        let (model, store) = adultReadyForCeilingWithEvolutionPending()
        model.finishEvolution()
        model.answerCeiling(.harder)
        #expect(!model.askingCeiling)
        #expect(store.engine.goalForNewDay(stage: .adult, goalOverride: store.profile().goalOverride) == 3)
    }

    @Test func logEvolveUndo() {
        let clock = TestClock(at("2026-11-01 12:00"))
        let store = berlinStore(clock)
        logGoalDays(store, clock, from: "2026-11-01", count: 6)
        clock.now = at("2026-11-07 12:00")
        let model = HomeModel(store: store)
        model.onAppear()
        model.addPalm()
        model.addPalm()
        model.finishEvolution()
        model.undo()
        #expect(model.displayStage == .teen)
        #expect(model.strengthDays == 6)
        #expect(model.evolution == nil)
    }

    /// 33 days at goal (the last three at the adult goal of 4), evolutions never shown.
    private func adultReadyForCeilingWithEvolutionPending() -> (HomeModel, ProgressStore) {
        let clock = TestClock(at("2026-01-01 12:00"))
        let store = berlinStore(clock)
        logGoalDays(store, clock, from: "2026-01-01", count: 33)
        clock.now = at("2026-02-03 12:00")
        let model = HomeModel(store: store)
        model.onAppear()
        return (model, store)
    }
}
