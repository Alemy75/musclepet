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
}
