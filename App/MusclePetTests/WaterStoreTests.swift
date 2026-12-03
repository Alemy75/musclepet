import Foundation
import MusclePetCore
import SwiftData
import Testing
@testable import MusclePet

/// Water in the store and the move to schema version 2 (plan 7, task 2).
@MainActor
struct WaterStoreTests {
    private let today = DayKey(year: 2026, month: 12, day: 3)

    /// A store whose beaver is already a teen (water is open), with its own water settings.
    private func teenStore(_ clock: TestClock, defaults: UserDefaults = freshDefaults()) -> ProgressStore {
        let store = ProgressStore.inMemory(clock: DayClock(calendar: calendar("Europe/Berlin")), now: { clock.now },
                                           waterDefaults: defaults)
        store.markShown(.evolved(to: .teen))
        return store
    }

    private func glasses(_ store: ProgressStore, _ count: Int, on day: DayKey? = nil) {
        for _ in 0..<count { store.log(.water, on: day ?? store.today) }
    }

    @Test func v1StoreOpensAsV2() throws {                        // Review Focus 1
        let dir = FileManager.default.temporaryDirectory.appending(path: "v1-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appending(path: "MusclePet.store")
        do {
            let old = try ModelContainer(for: Schema(versionedSchema: SchemaV1.self),
                                         configurations: ModelConfiguration(url: url))
            for _ in 0..<3 { old.mainContext.insert(PalmEntry(createdAt: .now, dayNumber: today.number)) }
            old.mainContext.insert(DayRecord(dayNumber: today.number, goal: 3))
            old.mainContext.insert(PetProfileRecord(name: "Пончик", createdDayNumber: 20261101))
            try old.mainContext.save()
        }
        for _ in 0..<2 {                                          // the second launch changes nothing
            let container = try ProgressStore.makeContainer(at: url)
            let clock = TestClock(at("2026-12-03 12:00"))
            let store = ProgressStore(context: container.mainContext, clock: DayClock(calendar: calendar("Europe/Berlin")),
                                      now: { clock.now }, waterDefaults: freshDefaults())
            #expect(store.name == "Пончик")
            #expect(store.days(for: .protein)[today] == DayLog(palms: 3, goal: 3))
            #expect(store.days(for: .water).isEmpty)
        }
    }

    @Test func waterLogAndUndo() {
        let store = teenStore(TestClock(at("2026-12-03 12:00")))
        glasses(store, 3)
        #expect(store.days(for: .water)[today] == DayLog(palms: 3, goal: 6))
        #expect(store.undo(.water, on: today))
        #expect(store.days(for: .water)[today]?.palms == 2)
    }

    @Test func waterLockedForBaby() {
        let store = berlinStore(TestClock(at("2026-12-03 12:00")))
        #expect(!store.isUnlocked(.water))
        #expect(!store.log(.water, on: today))
        #expect(store.days(for: .water).isEmpty)
    }

    @Test func waterCapIs15() {
        let store = teenStore(TestClock(at("2026-12-03 12:00")))
        glasses(store, 15)
        #expect(!store.log(.water, on: today))
        #expect(store.days(for: .water)[today]?.palms == 15)
    }

    @Test func waterGoalFixedAtDayStart() {                       // Review Focus 3
        let defaults = freshDefaults()
        let clock = TestClock(at("2026-12-03 12:00"))
        let store = teenStore(clock, defaults: defaults)
        glasses(store, 1)
        WaterSettings.setGoal(8, defaults: defaults)
        #expect(store.days(for: .water)[today]?.goal == 6)
        clock.now = at("2026-12-04 12:00")
        glasses(store, 1)
        #expect(store.days(for: .water)[today.adding(days: 1)]?.goal == 8)
        #expect(store.days(for: .water)[today]?.goal == 6)
    }

    @Test func waterGoalAppliesTodayBeforeFirstGlass() {          // Review Focus 3
        let defaults = freshDefaults()
        let store = teenStore(TestClock(at("2026-12-03 12:00")), defaults: defaults)
        WaterSettings.setGoal(8, defaults: defaults)
        glasses(store, 1)
        #expect(store.days(for: .water)[today]?.goal == 8)
    }

    @Test func yesterdayWater() {
        let store = teenStore(TestClock(at("2026-12-03 12:00")))
        #expect(store.log(.water, on: today.adding(days: -1)))
        #expect(store.days(for: .water)[today.adding(days: -1)] == DayLog(palms: 1, goal: 6))
        #expect(!store.log(.water, on: today.adding(days: -2)))
    }

    @Test func waterDoesNotTouchProtein() {
        let store = teenStore(TestClock(at("2026-12-03 12:00")))
        log(store, 1)
        let before = store.snapshot()
        let protein = store.days(for: .protein)
        glasses(store, 6)
        #expect(store.days(for: .protein) == protein)
        #expect(store.snapshot() == before)
    }
}
