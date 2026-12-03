import Testing
@testable import MusclePetCore

/// Goals (engagement design §6.1): protein and water share the log rules, each with its own cap
/// and the stage it opens at.
struct GoalsTests {
    private let engine = ProgressEngine()
    private let today = d(2026, 12, 3)

    @Test func waterCapIs15() {
        #expect(engine.canLog(.water, on: today, today: today, days: [today: DayLog(palms: 14, goal: 6)]))
        #expect(!engine.canLog(.water, on: today, today: today, days: [today: DayLog(palms: 15, goal: 6)]))
        #expect(engine.canLog(.protein, on: today, today: today, days: [today: DayLog(palms: 9, goal: 2)]))
        #expect(!engine.canLog(.protein, on: today, today: today, days: [today: DayLog(palms: 10, goal: 2)]))
    }

    @Test func onlyTodayAndYesterday() {
        #expect(engine.canLog(.water, on: today.adding(days: -1), today: today, days: [:]))
        #expect(!engine.canLog(.water, on: today.adding(days: -2), today: today, days: [:]))
        #expect(!engine.canLog(.water, on: today.adding(days: 1), today: today, days: [:]))
    }

    @Test func undoNeedsAGlass() {
        #expect(!engine.canUndo(.water, on: today, today: today, days: [:]))
        #expect(engine.canUndo(.water, on: today, today: today, days: [today: DayLog(palms: 1, goal: 6)]))
        #expect(!engine.canUndo(.water, on: today.adding(days: -2), today: today,
                                days: [today.adding(days: -2): DayLog(palms: 3, goal: 6)]))
    }

    @Test func waterOpensAtShownTeen() {
        let baby = ProfileState(createdDay: today)
        #expect(!engine.isUnlocked(.water, profile: baby))
        #expect(engine.isUnlocked(.protein, profile: baby))
        #expect(engine.isUnlocked(.water, profile: ProfileState(createdDay: today, highestStage: .teen)))
        #expect(engine.isUnlocked(.water, profile: ProfileState(createdDay: today, highestStage: .adult)))
    }

    @Test func waterGoalClamped() {
        #expect(engine.waterGoal(setting: nil) == 6)
        #expect(engine.waterGoal(setting: 3) == 4)
        #expect(engine.waterGoal(setting: 11) == 10)
        #expect(engine.waterGoal(setting: 8) == 8)
    }

    @Test func specsFollowTheConfig() {
        #expect(engine.spec(.protein) == GoalSpec(id: .protein, dailyCap: 10, unlockStage: .baby))
        #expect(engine.spec(.water) == GoalSpec(id: .water, dailyCap: 15, unlockStage: .teen))
    }
}
