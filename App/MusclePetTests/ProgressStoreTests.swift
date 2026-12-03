import Foundation
import MusclePetCore
import SwiftData
import Testing
@testable import MusclePet

@MainActor
struct ProgressStoreTests {
    @Test func logAndUndoToday() {
        let clock = TestClock(at("2026-12-03 12:00"))
        let store = berlinStore(clock)
        let today = store.today
        #expect(store.logPalm(on: today))
        #expect(store.logPalm(on: today))
        #expect(store.days()[today] == DayLog(palms: 2, goal: 2))
        #expect(store.undoPalm(on: today))
        #expect(store.days()[today] == DayLog(palms: 1, goal: 2))
    }

    @Test func goalIsFixedAtDayStart() {
        let clock = TestClock(at("2026-12-01 12:00"))
        let store = berlinStore(clock)
        for day in 1...7 {
            clock.now = at("2026-12-0\(day) 12:00")
            log(store, 2)
        }
        // the 7th strength day made a teen, but today's goal was fixed at 2 this morning
        #expect(store.days()[store.today]?.goal == 2)
        clock.now = at("2026-12-08 09:00")
        store.ensureDayRecord(for: store.today)
        #expect(store.days()[store.today]?.goal == 3)
    }

    @Test func tenPalmsCap() {                                   // Review Focus 4
        let clock = TestClock(at("2026-12-03 12:00"))
        let store = berlinStore(clock)
        var results: [Bool] = []
        for _ in 0..<11 { results.append(store.logPalm(on: store.today)) }
        #expect(store.days()[store.today]?.palms == 10)
        #expect(results.last == false)
    }

    @Test func onlyTodayAndYesterday() {
        let clock = TestClock(at("2026-12-03 12:00"))
        let store = berlinStore(clock)
        #expect(!store.logPalm(on: store.today.adding(days: -2)))
        #expect(store.logPalm(on: store.today.adding(days: -1)))
    }

    @Test func firstDayYesterday() {                              // Review Focus 5
        let clock = TestClock(at("2026-12-03 12:00"))
        let store = berlinStore(clock)
        _ = store.profile()
        let yesterday = store.today.adding(days: -1)
        #expect(store.logPalm(on: yesterday))
        #expect(store.days()[yesterday]?.goal == 2)
        #expect(store.snapshot().mood == .normal)
    }

    @Test func timeZoneTravelKeepsDays() throws {                 // Review Focus 1
        let container = try ProgressStore.makeContainer(inMemory: true)
        let instant = at("2026-12-03 23:00")                       // Berlin: Dec 3; Tokyo: Dec 4, 07:00
        let berlin = ProgressStore(context: container.mainContext, clock: DayClock(calendar: calendar("Europe/Berlin")), now: { instant })
        berlin.logPalm(on: berlin.today)
        let tokyo = ProgressStore(context: container.mainContext, clock: DayClock(calendar: calendar("Asia/Tokyo")), now: { instant })
        #expect(tokyo.today == DayKey(year: 2026, month: 12, day: 4))
        let days = tokyo.days()
        #expect(days[DayKey(year: 2026, month: 12, day: 3)]?.palms == 1)
        #expect(days[DayKey(year: 2026, month: 12, day: 4)] == nil)
    }

    @Test func systemClockFollowsTimeZoneChanges() {             // final review #1
        let saved = NSTimeZone.default
        defer { NSTimeZone.default = saved }
        NSTimeZone.default = TimeZone(identifier: "Europe/Berlin")!
        let clock = ProgressStore.systemClock()
        let instant = at("2026-12-03 23:00")
        #expect(clock.dayKey(for: instant) == DayKey(year: 2026, month: 12, day: 3))
        NSTimeZone.default = TimeZone(identifier: "Asia/Tokyo")!      // flew to Tokyo, app stayed suspended
        #expect(clock.dayKey(for: instant) == DayKey(year: 2026, month: 12, day: 4))
    }

    @Test func unknownShownEventIsIgnored() throws {
        let clock = TestClock(at("2026-12-03 12:00"))
        let store = berlinStore(clock)
        _ = store.profile()
        let record = try #require(try store.context.fetch(FetchDescriptor<PetProfileRecord>()).first)
        record.shownEvents = ["futureEvent", "evolvedToTeen"]
        #expect(store.profile().shownEvents == [.evolvedToTeen])
    }

    @Test(arguments: [false, true])
    func oldestProfileWins(oldestFirst: Bool) {                   // final review #3
        let clock = TestClock(at("2026-12-03 12:00"))
        let store = berlinStore(clock)
        let newer = PetProfileRecord(name: "Новый", createdDayNumber: 20261203)
        let older = PetProfileRecord(name: "Старый", createdDayNumber: 20261101)
        for record in oldestFirst ? [older, newer] : [newer, older] { store.context.insert(record) }
        #expect(store.name == "Старый")
        #expect(store.profile().createdDay == DayKey(year: 2026, month: 11, day: 1))
    }

    @Test func fallbackStoreIsVisibleToTheScreen() {               // final review #3
        let clock = TestClock(at("2026-12-03 12:00"))
        let store = ProgressStore.inMemory(clock: DayClock(calendar: calendar("Europe/Berlin")), now: { clock.now },
                                           isFallback: true)
        let model = HomeModel(store: store)
        model.onAppear()
        #expect(model.storageProblem)
        #expect(!HomeModel(store: berlinStore(clock)).storageProblem)
    }

    @Test func markShownPersistsTheStage() {
        let clock = TestClock(at("2026-12-03 12:00"))
        let store = berlinStore(clock)
        store.markShown(.evolved(to: .teen))
        #expect(store.profile().highestStage == .teen)
        #expect(store.profile().shownEvents.contains(.evolvedToTeen))
    }

    @Test func onboardingFlagPersists() {
        let store = berlinStore(TestClock(at("2026-12-03 12:00")))
        #expect(!store.onboardingDone)
        store.completeOnboarding()
        #expect(store.onboardingDone)
    }

    @Test func nameIsTrimmedAndValidated() {
        let store = berlinStore(TestClock(at("2026-12-03 12:00")))
        #expect(store.setName("  Пончик "))
        #expect(store.name == "Пончик")
        #expect(!store.setName("   "))
        #expect(!store.setName(String(repeating: "б", count: 21)))
        #expect(store.name == "Пончик")
        #expect(store.setName(String(repeating: "б", count: 20)))
    }

    @Test func ceilingAnswerSetsGoal() {
        let store = berlinStore(TestClock(at("2026-12-03 12:00")))
        store.answerCeiling(.more)
        #expect(store.profile().goalOverride == 5)
        #expect(store.profile().shownEvents.contains(.ceilingQuestion))
    }

    @Test func manualGoalOnlyForAdult() {
        let store = berlinStore(TestClock(at("2026-12-03 12:00")))
        #expect(!store.setManualGoal(5))
        store.seedStrengthDays(30)
        store.markShown(.evolved(to: .teen))
        store.markShown(.evolved(to: .adult))
        #expect(store.setManualGoal(9))
        #expect(store.profile().goalOverride == 6)
    }

    @Test func seedMakesStrengthDays() {
        let store = berlinStore(TestClock(at("2026-12-03 12:00")))
        store.seedStrengthDays(6)
        let snapshot = store.snapshot()
        #expect(snapshot.strengthDays == 6)
        #expect(store.days()[store.today] == nil || store.days()[store.today]?.palms == 0)
        #expect((store.days()[store.today.adding(days: -1)]?.palms ?? 0) == 0)
    }

    @Test func newProfileIsNamedBobbi() {
        let clock = TestClock(at("2026-12-03 12:00"))
        let store = berlinStore(clock)
        #expect(store.profile().createdDay == store.today)
        #expect(store.name == "Бобби")
        store.setName("Пончик")
        #expect(store.name == "Пончик")
    }
}
