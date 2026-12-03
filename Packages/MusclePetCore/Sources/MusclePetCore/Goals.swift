/// A goal the user marks during the day with a tap (engagement design §6.1).
/// Protein grows the beaver; water and later goals are daily tasks.
public enum GoalID: String, Sendable, Codable, CaseIterable {
    case protein
    case water
}

/// What differs between goals; the log rules themselves are shared.
public struct GoalSpec: Sendable, Equatable {
    public let id: GoalID
    /// Entries allowed in one day.
    public let dailyCap: Int
    /// The stage the user must have seen for the goal to open.
    public let unlockStage: Stage

    public init(id: GoalID, dailyCap: Int, unlockStage: Stage) {
        self.id = id
        self.dailyCap = dailyCap
        self.unlockStage = unlockStage
    }
}

extension ProgressEngine {
    public func spec(_ goal: GoalID) -> GoalSpec {
        switch goal {
        case .protein: GoalSpec(id: .protein, dailyCap: config.maxPalmsPerDay, unlockStage: .baby)
        case .water: GoalSpec(id: .water, dailyCap: config.maxGlassesPerDay, unlockStage: config.waterUnlockStage)
        }
    }

    /// Entries can be added to today or yesterday only, up to the goal's daily cap.
    /// `days` are that goal's day logs (for water `palms` counts glasses).
    public func canLog(_ goal: GoalID, on day: DayKey, today: DayKey, days: [DayKey: DayLog]) -> Bool {
        isEditable(day, today: today) && (days[day]?.palms ?? 0) < spec(goal).dailyCap
    }

    /// Entries can be removed from today or yesterday only, if there is one.
    public func canUndo(_ goal: GoalID, on day: DayKey, today: DayKey, days: [DayKey: DayLog]) -> Bool {
        isEditable(day, today: today) && (days[day]?.palms ?? 0) > 0
    }

    /// A goal opens once the user has seen its stage (the shown stage, like everywhere on screen).
    public func isUnlocked(_ goal: GoalID, profile: ProfileState) -> Bool {
        profile.highestStage >= spec(goal).unlockStage
    }

    /// The daily water goal from the setting: 6 glasses unless set, kept within 4…10.
    public func waterGoal(setting: Int?) -> Int {
        guard let setting else { return config.waterGoalDefault }
        return min(max(setting, config.waterGoalRange.lowerBound), config.waterGoalRange.upperBound)
    }
}
