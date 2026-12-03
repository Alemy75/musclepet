import Foundation
import MusclePetCore
import SwiftUI
import Testing
import WidgetKit
@testable import MusclePet

/// The widget's state file: today and three days ahead "if nothing is logged" (design §6.6).
@MainActor
struct WidgetStateTests {
    private func store(_ time: String = "2026-12-03 12:00") -> (ProgressStore, TestClock) {
        let clock = TestClock(at(time))
        return (berlinStore(clock), clock)
    }

    @Test func todayMatchesHome() {
        let (store, _) = store()
        log(store, 1)
        let home = HomeModel(store: store)
        home.onAppear()
        let today = WidgetState.make(store: store).days[0]
        #expect(today.day == 20261203)
        #expect(today.palms == home.selectedPalms)
        #expect(today.goal == home.selectedGoal)
        #expect(today.mood == home.mood)
        #expect(today.stage == home.displayStage)
    }

    @Test func nextDaysWithoutLogs() {                          // Review Focus 3
        let (store, clock) = store("2026-12-01 12:00")
        store.ensureDayRecord(for: store.today)                // the beaver was there since 1 December
        clock.now = at("2026-12-03 12:00")
        log(store, 1)                                          // 3 December: 1 of 2
        let days = WidgetState.make(store: store).days
        #expect(days.map(\.day) == [20261203, 20261204, 20261205, 20261206])
        #expect(days[1].palms == 0)
        #expect(days[1].goal == 2)
        #expect(days[1].startsAt == at("2026-12-04 04:00"))
        #expect(days.map(\.mood) == [.normal, .normal, .sleepy, .sad])
    }

    @Test func shownStageOnly() {                              // Review Focus 3
        let (store, _) = store()
        store.seedStrengthDays(6)
        log(store, 2)                                          // the 7th strength day: teen, not shown yet
        #expect(WidgetState.make(store: store).days.allSatisfy { $0.stage == .baby })
    }

    @Test func entriesFollowBoundary() {
        let (store, clock) = store()
        let state = WidgetState.make(store: store)
        clock.now = at("2026-12-04 03:00")                       // still 3 December in the app
        let entries = state.entries(now: clock.now)
        #expect(entries.first?.date == clock.now)
        #expect(entries.first?.day.day == 20261203)
        #expect(entries.dropFirst().first?.date == at("2026-12-04 04:00"))
        #expect(entries.dropFirst().first?.day.day == 20261204)
        #expect(entries.count == 4)
        let late = state.entries(now: at("2026-12-20 12:00"))   // not opened for weeks: the last day stays
        #expect(late.map(\.day.day) == [20261206])
    }

    @Test func widgetWaterForTeen() {                            // plan 7
        let (store, _) = store()
        store.markShown(.evolved(to: .teen))
        for _ in 0..<3 { store.log(.water, on: store.today) }
        let days = WidgetState.make(store: store).days
        #expect(days[0].glasses == 3)
        #expect(days[0].waterGoal == 6)
        #expect(days[1].glasses == 0)
        #expect(days[1].waterGoal == 6)
    }

    @Test func widgetNoWaterForBaby() {                           // plan 7 Review Focus 2
        let (store, _) = store()
        store.seedStrengthDays(6)
        log(store, 2)                                          // the 7th strength day, evolution not shown
        #expect(WidgetState.make(store: store).days.allSatisfy { $0.glasses == nil && $0.waterGoal == nil })
    }

    @Test func oldWidgetFileStillReads() throws {                 // a file written by plan 4's app
        let json = #"{"name":"Бобби","days":[{"day":20261203,"startsAt":0,"stage":1,"mood":1,"palms":2,"goal":3}]}"#
        let state = try JSONDecoder().decode(WidgetState.self, from: Data(json.utf8))
        #expect(state.days.first?.palms == 2)
        #expect(state.days.first?.glasses == nil)
    }

    @Test func fileRoundTrip() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: "widget-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let file = WidgetStateFile(directory: directory)
        #expect(file.read() == nil)
        let (store, _) = store()
        let state = WidgetState.make(store: store)
        try file.write(state)
        #expect(file.read() == state)
    }
}

/// Renders both widget sizes for a look at the art (attachments of the test run).
@MainActor
struct WidgetViewsRenderTests {
    private func render(_ day: WidgetDay, _ family: WidgetFamily, large: Bool = false) throws -> Data {
        let size = family == .systemSmall ? CGSize(width: 170, height: 170) : CGSize(width: 364, height: 170)
        let view = BeaverWidgetView(day: day, name: "Бобби", family: family)
            .padding(16)                                       // the system's widget content margins
            .frame(width: size.width, height: size.height)
            .background(Color.lodgeWall)
            .environment(\.dynamicTypeSize, large ? .accessibility3 : .large)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        return try #require(renderer.uiImage?.pngData())
    }

    @Test(arguments: [WidgetFamily.systemSmall, .systemMedium])
    func renders(_ family: WidgetFamily) throws {
        let happyBaby = WidgetDay(day: 20261203, startsAt: .now, stage: .baby, mood: .happy, palms: 2, goal: 2)
        let sadAdult = WidgetDay(day: 20261203, startsAt: .now, stage: .adult, mood: .sad, palms: 0, goal: 5)
        let teenWithWater = WidgetDay(day: 20261203, startsAt: .now, stage: .teen, mood: .normal, palms: 1, goal: 3,
                                      glasses: 3, waterGoal: 6)
        let name = family == .systemSmall ? "small" : "medium"
        for (label, day, large) in [("baby-happy", happyBaby, false), ("adult-sad", sadAdult, false),
                                    ("adult-sad-large", sadAdult, true), ("teen-water", teenWithWater, false),
                                    ("teen-water-large", teenWithWater, true)] {
            let png = try render(day, family, large: large)
            #expect(png.count > 5_000)                         // a real picture, not an empty frame
            Attachment.record(png, named: "widget-\(name)-\(label).png")
        }
    }
}
