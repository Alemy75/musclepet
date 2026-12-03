import Foundation
import MusclePetCore
import SwiftData
import Testing
@testable import MusclePet

/// The debug menu's tools (DEBUG builds only).
@MainActor
struct DebugToolsTests {
    @Test func wipeEmptiesStore() throws {
        let store = berlinStore(TestClock(at("2026-12-03 12:00")))
        store.seedStrengthDays(3)
        log(store, 1)
        DebugTools.wipe(store)
        #expect(store.days().isEmpty)
        #expect(try store.context.fetchCount(FetchDescriptor<PalmEntry>()) == 0)
        #expect(!store.onboardingDone)                          // a wiped app starts with onboarding
    }

    @Test func timeOffsetMovesToday() {
        let defaults = freshDefaults()
        let clock = TestClock(at("2026-12-03 12:00"))
        let store = ProgressStore.inMemory(clock: DayClock(calendar: calendar("Europe/Berlin")),
                                           now: { DebugTools.now(from: clock.now, defaults: defaults) })
        #expect(store.today == DayKey(year: 2026, month: 12, day: 3))
        DebugTools.setTimeOffset(86_400, defaults: defaults)
        #expect(store.today == DayKey(year: 2026, month: 12, day: 4))
        DebugTools.setTimeOffset(0, defaults: defaults)
        #expect(store.today == DayKey(year: 2026, month: 12, day: 3))
    }

    @Test func seedThenEvolutionPending() {
        let store = berlinStore(TestClock(at("2026-12-03 12:00")))
        log(store, 1)
        DebugTools.seed(store, strengthDays: 6)
        #expect(store.onboardingDone)                           // seeding lands on the home screen
        #expect(store.snapshot().strengthDays == 6)
        let model = HomeModel(store: store, defaults: freshDefaults())
        model.onAppear()
        model.addPalm()
        model.addPalm()
        #expect(model.evolution != nil)
    }

    @Test func debugUnlockWater() {                              // plan 7
        let defaults = freshDefaults()
        let store = ProgressStore.inMemory(clock: DayClock(calendar: calendar("Europe/Berlin")),
                                           now: { at("2026-12-03 12:00") }, waterDefaults: defaults)
        #expect(!store.isUnlocked(.water))
        DebugTools.setUnlockWater(true, defaults: defaults)
        #expect(store.isUnlocked(.water))
        let model = HomeModel(store: store, defaults: freshDefaults())
        model.onAppear()
        #expect(model.waterUnlocked)
        #expect(store.log(.water, on: store.today))
    }

    @Test func debugTodayOffset() {
        let now = at("2026-12-03 09:30")
        let offset = DebugTools.offset(toReach: DayKey(year: 2026, month: 12, day: 15), from: now,
                                       calendar: calendar("Europe/Berlin"))
        #expect(now.addingTimeInterval(offset) == at("2026-12-15 12:00"))
    }
}
