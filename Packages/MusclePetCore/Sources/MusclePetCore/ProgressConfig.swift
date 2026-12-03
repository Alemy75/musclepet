/// Every number of the progression mechanic in one place (design §5).
/// Test builds can swap it through the debug menu.
public struct ProgressConfig: Sendable, Equatable {
    /// Strength days needed to become a teen.
    public var teenThreshold = 7
    /// Strength days needed to become an adult.
    public var adultThreshold = 30
    public var babyGoal = 2
    public var teenGoal = 3
    /// Default ceiling: the adult goal before the user adjusts it.
    public var adultGoal = 4
    public var minGoal = 2
    public var maxGoal = 6
    /// Strength days at the default ceiling before asking "How is your goal?".
    public var ceilingQuestionAfter = 3
    public var maxPalmsPerDay = 10
    /// Water (engagement design §6.1): glasses a day by default, the range in the settings,
    /// the most glasses in one day and the stage it opens at.
    public var waterGoalDefault = 6
    public var waterGoalRange = 4...10
    public var maxGlassesPerDay = 15
    public var waterUnlockStage: Stage = .teen
    /// Local hour at which a new day starts.
    public var boundaryHour = 4

    public init() {}

    public static let standard = ProgressConfig()
}
