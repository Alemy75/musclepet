import Foundation
import Testing
@testable import MusclePetCore

private func strengthRun(_ n: Int, goal: Int = 2) -> [DayKey: DayLog] {
    Dictionary(uniqueKeysWithValues: (0..<n).map { (d(2026, 1, 1).adding(days: $0), DayLog(palms: goal, goal: goal)) })
}

private let fresh = ProfileState(createdDay: d(2026, 1, 1))

struct PetEventsTests {
    @Test func teenEvolutionPending() {
        #expect(ProgressEngine().pendingEvents(days: strengthRun(7), profile: fresh) == [.evolved(to: .teen)])
    }

    @Test func bothEvolutionsInOrder() {
        #expect(ProgressEngine().pendingEvents(days: strengthRun(30), profile: fresh)
                == [.evolved(to: .teen), .evolved(to: .adult)])
    }

    @Test func shownEvolutionNotRepeated() {
        var p = fresh
        p.shownEvents = [.evolvedToTeen]
        #expect(ProgressEngine().pendingEvents(days: strengthRun(30), profile: p) == [.evolved(to: .adult)])
    }

    @Test func ceilingAfterThreeDaysAtFour() {
        var days = strengthRun(30)
        for i in 0..<3 { days[d(2026, 3, 1).adding(days: i)] = DayLog(palms: 4, goal: 4) }
        var p = fresh
        p.shownEvents = [.evolvedToTeen, .evolvedToAdult]
        p.highestStage = .adult
        #expect(ProgressEngine().pendingEvents(days: days, profile: p) == [.askCeiling])
        days.removeValue(forKey: d(2026, 3, 3))
        #expect(ProgressEngine().pendingEvents(days: days, profile: p) == [])
    }

    @Test func markShownRaisesStage() {
        let p = ProgressEngine().markShown(.evolved(to: .teen), profile: fresh)
        #expect(p.highestStage == .teen && p.shownEvents.contains(.evolvedToTeen))
    }

    @Test func ceilingAnswers() {
        let e = ProgressEngine()
        #expect(e.applyCeilingAnswer(.more, profile: fresh).goalOverride == 5)
        #expect(e.applyCeilingAnswer(.harder, profile: fresh).goalOverride == 3)
        #expect(e.applyCeilingAnswer(.justRight, profile: fresh).goalOverride == 4)
        #expect(e.applyCeilingAnswer(.more, profile: fresh).shownEvents.contains(.ceilingQuestion))
    }

    @Test func manualGoalOnlyForAdult() {
        let e = ProgressEngine()
        #expect(e.setManualGoal(6, days: strengthRun(30), profile: fresh)?.goalOverride == 6)
        #expect(e.setManualGoal(9, days: strengthRun(30), profile: fresh)?.goalOverride == 6)
        #expect(e.setManualGoal(5, days: strengthRun(7), profile: fresh) == nil)
    }
}
