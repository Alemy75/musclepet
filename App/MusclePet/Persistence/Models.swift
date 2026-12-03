import Foundation
import SwiftData

// The models of schema version 1 (see Schema.swift). A later version gets its own copies
// in its own schema enum and a migration stage.
extension SchemaV1 {
    /// One palm portion of protein. Its day is fixed when it is logged, so later time-zone
    /// changes never move it to another day.
    @Model
    final class PalmEntry {
        var createdAt: Date
        /// The app day (04:00 boundary) as `yyyymmdd`.
        var dayNumber: Int

        init(createdAt: Date, dayNumber: Int) {
            self.createdAt = createdAt
            self.dayNumber = dayNumber
        }
    }

    /// The goal of a day, fixed when the day is first touched (design §5.2).
    @Model
    final class DayRecord {
        @Attribute(.unique) var dayNumber: Int
        var goal: Int

        init(dayNumber: Int, goal: Int) {
            self.dayNumber = dayNumber
            self.goal = goal
        }
    }

    /// The beaver's persistent profile. Stored as plain fields: unknown event names written
    /// by a newer app version are skipped when read, never fatal.
    @Model
    final class PetProfileRecord {
        var name: String
        var createdDayNumber: Int
        var highestStage: Int
        var shownEvents: [String]
        var goalOverride: Int?
        /// Added in plan 3 with a default value, so existing stores migrate automatically.
        var onboardingDone: Bool = false

        init(name: String, createdDayNumber: Int, highestStage: Int = 0, shownEvents: [String] = [],
             goalOverride: Int? = nil, onboardingDone: Bool = false) {
            self.name = name
            self.createdDayNumber = createdDayNumber
            self.highestStage = highestStage
            self.shownEvents = shownEvents
            self.goalOverride = goalOverride
            self.onboardingDone = onboardingDone
        }
    }
}

// The models schema version 2 adds (see Schema.swift).
extension SchemaV2 {
    /// One entry of a goal after protein, e.g. a glass of water. Its day is fixed when logged.
    @Model
    final class GoalEntry {
        /// `GoalID.rawValue`.
        var goal: String
        var createdAt: Date
        /// The app day (04:00 boundary) as `yyyymmdd`.
        var dayNumber: Int

        init(goal: String, createdAt: Date, dayNumber: Int) {
            self.goal = goal
            self.createdAt = createdAt
            self.dayNumber = dayNumber
        }
    }

    /// A goal's target for one day, fixed the first time the day is touched.
    @Model
    final class GoalDayRecord {
        /// "water-20261203": one record per goal and day (iOS 17 has no compound unique keys).
        @Attribute(.unique) var key: String
        var goal: String
        var dayNumber: Int
        var target: Int

        init(goal: String, dayNumber: Int, target: Int) {
            self.key = "\(goal)-\(dayNumber)"
            self.goal = goal
            self.dayNumber = dayNumber
            self.target = target
        }
    }
}
