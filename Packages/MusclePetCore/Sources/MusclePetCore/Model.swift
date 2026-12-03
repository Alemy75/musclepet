/// Growth stage of the beaver. Raw values are part of the Rive contract (design §9.4).
public enum Stage: Int, Sendable, Codable, Comparable, CaseIterable {
    case baby = 0
    case teen = 1
    case adult = 2

    public static func < (lhs: Stage, rhs: Stage) -> Bool { lhs.rawValue < rhs.rawValue }
}

/// Mood of the beaver. Raw values are part of the Rive contract (design §9.4).
public enum Mood: Int, Sendable, Codable {
    case normal = 0
    case happy = 1
    case sleepy = 2
    case sad = 3
}

/// One day of protein logging: palms eaten and the goal fixed at the start of that day.
public struct DayLog: Sendable, Equatable, Codable {
    public var palms: Int
    public var goal: Int

    public init(palms: Int, goal: Int) {
        self.palms = palms
        self.goal = goal
    }
}

/// One-time moments that have already been shown to the user.
public enum ShownEvent: String, Sendable, Codable, Hashable {
    case evolvedToTeen
    case evolvedToAdult
    case ceilingQuestion
}

/// Persistent facts about the pet that cannot be derived from the day logs.
public struct ProfileState: Sendable, Equatable, Codable {
    public var createdDay: DayKey
    /// Highest stage ever reached. Never goes down, even if a strength day is undone.
    public var highestStage: Stage
    public var shownEvents: Set<ShownEvent>
    /// Goal chosen by the user once adult (ceiling question or settings).
    public var goalOverride: Int?

    public init(createdDay: DayKey,
                highestStage: Stage = .baby,
                shownEvents: Set<ShownEvent> = [],
                goalOverride: Int? = nil) {
        self.createdDay = createdDay
        self.highestStage = highestStage
        self.shownEvents = shownEvents
        self.goalOverride = goalOverride
    }
}

/// Pure progression rules. Every rule group lives in its own `extension ProgressEngine`.
public struct ProgressEngine: Sendable {
    public let config: ProgressConfig

    public init(config: ProgressConfig = .standard) {
        self.config = config
    }
}
