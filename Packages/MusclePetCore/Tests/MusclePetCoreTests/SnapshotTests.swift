import Foundation
import Testing
@testable import MusclePetCore

private let today = d(2026, 12, 3)

struct SnapshotTests {
    @Test func freshProfileSnapshot() {
        let s = ProgressEngine().snapshot(today: today, days: [:], profile: ProfileState(createdDay: today))
        #expect(s == ProgressSnapshot(today: today, todayPalms: 0, todayGoal: 2, strengthDays: 0,
                                      stage: .baby, mood: .normal, pendingEvents: []))
    }

    @Test func seventhStrengthDayEvolvesButGoalStaysUntilTomorrow() {
        var days: [DayKey: DayLog] = [:]
        for i in 1...6 { days[d(2026, 11, i)] = DayLog(palms: 2, goal: 2) }
        days[today] = DayLog(palms: 2, goal: 2)
        let s = ProgressEngine().snapshot(today: today, days: days, profile: ProfileState(createdDay: d(2026, 11, 1)))
        #expect(s.stage == .teen && s.todayGoal == 2 && s.mood == .happy && s.pendingEvents == [.evolved(to: .teen)])
    }

    @Test func loggingWindowAndDailyCap() {
        let e = ProgressEngine()
        #expect(e.canLog(on: today, today: today, days: [today: DayLog(palms: 9, goal: 2)]))
        #expect(!e.canLog(on: today, today: today, days: [today: DayLog(palms: 10, goal: 2)]))
        #expect(e.canLog(on: today.adding(days: -1), today: today, days: [:]))
        #expect(!e.canLog(on: today.adding(days: -2), today: today, days: [:]))
        #expect(!e.canLog(on: today.adding(days: 1), today: today, days: [:]))
        #expect(!e.canUndo(on: today, today: today, days: [:]))
        #expect(e.canUndo(on: today, today: today, days: [today: DayLog(palms: 1, goal: 2)]))
    }

    @Test func yesterdayLogReactions() {
        let e = ProgressEngine()
        func snap(_ day: DayKey, _ mood: Mood) -> ProgressSnapshot {
            ProgressSnapshot(today: day, todayPalms: 0, todayGoal: 2, strengthDays: 0, stage: .baby, mood: mood, pendingEvents: [])
        }
        let y = today.adding(days: -1)
        #expect(e.reactionsForLog(on: y, before: snap(today, .sleepy), after: snap(today, .normal)) == [.eat, .welcomeBack])
        #expect(e.reactionsForLog(on: y, before: snap(today, .normal), after: snap(today, .normal)) == [.eat])
    }

    @Test func dayChangedBetweenSnapshotsGivesNoReactions() {      // plan 2 Review Focus 2
        let e = ProgressEngine()
        let before = ProgressSnapshot(today: today.adding(days: -1), todayPalms: 1, todayGoal: 2, strengthDays: 0,
                                      stage: .baby, mood: .normal, pendingEvents: [])
        let after = ProgressSnapshot(today: today, todayPalms: 1, todayGoal: 2, strengthDays: 0,
                                     stage: .baby, mood: .normal, pendingEvents: [])
        #expect(e.reactionsForLog(on: today, before: before, after: after) == [])
    }

    @Test func undoRightAfterEvolution() {                        // plan 2 Review Focus 3
        let e = ProgressEngine()
        var days: [DayKey: DayLog] = [:]
        for i in 1...6 { days[d(2026, 11, i)] = DayLog(palms: 2, goal: 2) }
        days[today] = DayLog(palms: 2, goal: 2)
        var p = ProfileState(createdDay: d(2026, 11, 1))
        p = e.markShown(.evolved(to: .teen), profile: p)
        days[today] = DayLog(palms: 1, goal: 2)                     // undo the palm that made the 7th strength day
        let s = e.snapshot(today: today, days: days, profile: p)
        #expect(s.stage == .teen && s.strengthDays == 6 && s.pendingEvents == [])
    }

    @Test func reactionsOnLog() {
        func snap(_ palms: Int, _ mood: Mood) -> ProgressSnapshot {
            ProgressSnapshot(today: today, todayPalms: palms, todayGoal: 2, strengthDays: 0,
                             stage: .baby, mood: mood, pendingEvents: [])
        }
        let e = ProgressEngine()
        #expect(e.reactions(before: snap(0, .sleepy), after: snap(1, .normal)) == [.eat, .welcomeBack])
        #expect(e.reactions(before: snap(1, .normal), after: snap(2, .happy)) == [.eat, .celebrate])
        #expect(e.reactions(before: snap(2, .happy), after: snap(3, .happy)) == [.eat])   // over the goal: no reward
        #expect(e.reactions(before: snap(2, .happy), after: snap(1, .normal)) == [])      // undo
    }
}
