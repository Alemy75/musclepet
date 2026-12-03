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
