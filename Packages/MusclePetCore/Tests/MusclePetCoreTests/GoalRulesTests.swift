import Foundation
import Testing
@testable import MusclePetCore

struct GoalRulesTests {
    @Test func stageThresholds() {
        let e = ProgressEngine()
        #expect(e.stage(forStrengthDays: 0) == .baby)
        #expect(e.stage(forStrengthDays: 6) == .baby)
        #expect(e.stage(forStrengthDays: 7) == .teen)
        #expect(e.stage(forStrengthDays: 29) == .teen)
        #expect(e.stage(forStrengthDays: 30) == .adult)
    }

    @Test func goalPerStage() {
        let e = ProgressEngine()
        #expect(e.goalForNewDay(stage: .baby, goalOverride: nil) == 2)
        #expect(e.goalForNewDay(stage: .teen, goalOverride: nil) == 3)
        #expect(e.goalForNewDay(stage: .adult, goalOverride: nil) == 4)
        #expect(e.goalForNewDay(stage: .adult, goalOverride: 6) == 6)
        #expect(e.goalForNewDay(stage: .baby, goalOverride: 6) == 2)   // manual goal applies to adults only
    }

    @Test func corruptedOverrideIsClamped() {   // Review Focus 4
        let e = ProgressEngine()
        #expect(e.goalForNewDay(stage: .adult, goalOverride: 0) == 2)
        #expect(e.goalForNewDay(stage: .adult, goalOverride: 9) == 6)
    }

    @Test func adultNeverBeforeTeen() {         // Review Focus 5
        var c = ProgressConfig()
        c.teenThreshold = 10
        c.adultThreshold = 5
        let e = ProgressEngine(config: c)
        #expect(e.stage(forStrengthDays: 9) == .baby)
        #expect(e.stage(forStrengthDays: 10) == .adult)
    }

    @Test func countsStrengthDays() {
        let days = [d(2026, 12, 1): DayLog(palms: 2, goal: 2),
                    d(2026, 12, 2): DayLog(palms: 1, goal: 2),
                    d(2026, 12, 3): DayLog(palms: 5, goal: 3)]
        #expect(ProgressEngine().strengthDays(in: days) == 2)
    }

    @Test func storedGoalWins() {
        let p = ProfileState(createdDay: d(2026, 1, 1), highestStage: .adult)
        let days = [d(2026, 12, 3): DayLog(palms: 0, goal: 3)]
        #expect(ProgressEngine().goalForDay(d(2026, 12, 3), today: d(2026, 12, 3), days: days, profile: p) == 3)
    }

    @Test func backfilledYesterdayUsesHistoryBeforeIt() {   // Review Focus 1
        // 6 strength days before yesterday, today is the 7th (already a teen), yesterday has no record
        var days: [DayKey: DayLog] = [:]
        for i in 1...6 { days[d(2026, 11, i)] = DayLog(palms: 2, goal: 2) }
        days[d(2026, 12, 3)] = DayLog(palms: 2, goal: 2)
        let p = ProfileState(createdDay: d(2026, 11, 1))
        #expect(ProgressEngine().goalForDay(d(2026, 12, 2), today: d(2026, 12, 3), days: days, profile: p) == 2)
    }

    @Test func backfillAfterShownEvolutionKeepsOldGoal() {   // final review #1
        let e = ProgressEngine()
        var days: [DayKey: DayLog] = [:]
        for i in 1...6 { days[d(2026, 11, i)] = DayLog(palms: 2, goal: 2) }
        days[d(2026, 12, 3)] = DayLog(palms: 2, goal: 2)
        let p = e.markShown(.evolved(to: .teen), profile: ProfileState(createdDay: d(2026, 11, 1)))
        #expect(e.goalForDay(d(2026, 12, 2), today: d(2026, 12, 3), days: days, profile: p) == 2)
    }

    @Test func backfillIgnoresManualGoalSetToday() {          // final review #1
        var days: [DayKey: DayLog] = [:]
        for i in 0..<30 { days[d(2026, 1, 1).adding(days: i)] = DayLog(palms: 2, goal: 2) }
        days[d(2026, 12, 1)] = DayLog(palms: 4, goal: 4)
        days[d(2026, 12, 3)] = DayLog(palms: 0, goal: 4)
        let p = ProfileState(createdDay: d(2026, 1, 1), highestStage: .adult, goalOverride: 6)
        #expect(ProgressEngine().goalForDay(d(2026, 12, 2), today: d(2026, 12, 3), days: days, profile: p) == 4)
    }

    @Test func backfillDayAfterThresholdGetsNewStageGoal() {
        // Nov 1–7 are strength days (teen after Nov 7); Nov 8 back-filled → teen goal 3
        var days: [DayKey: DayLog] = [:]
        for i in 1...7 { days[d(2026, 11, i)] = DayLog(palms: 2, goal: 2) }
        days[d(2026, 11, 9)] = DayLog(palms: 0, goal: 3)
        let p = ProfileState(createdDay: d(2026, 11, 1), highestStage: .teen)
        #expect(ProgressEngine().goalForDay(d(2026, 11, 8), today: d(2026, 11, 9), days: days, profile: p) == 3)
    }

    @Test func newDayUsesCurrentProfile() {
        let p = ProfileState(createdDay: d(2026, 1, 1), highestStage: .adult, goalOverride: 6)
        #expect(ProgressEngine().goalForDay(d(2026, 12, 3), today: d(2026, 12, 3), days: [:], profile: p) == 6)
    }

    @Test func stageNeverDrops() {
        let p = ProfileState(createdDay: d(2026, 1, 1), highestStage: .teen)
        let days = [d(2026, 12, 3): DayLog(palms: 2, goal: 2)]
        #expect(ProgressEngine().currentStage(days: days, profile: p) == .teen)
    }

    @Test func futureDaysStillCount() {                    // Review Focus 2
        let days = [d(2026, 12, 10): DayLog(palms: 2, goal: 2), d(2026, 12, 1): DayLog(palms: 2, goal: 2)]
        #expect(ProgressEngine().strengthDays(in: days) == 2)
    }
}
