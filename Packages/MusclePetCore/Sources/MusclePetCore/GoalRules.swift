extension ProgressEngine {
    /// Stage earned by a total number of strength days.
    /// An adult threshold below the teen threshold (possible in a debug config)
    /// is lifted to the teen threshold, so adulthood never comes before the teen stage.
    public func stage(forStrengthDays n: Int) -> Stage {
        let adultThreshold = max(config.teenThreshold, config.adultThreshold)
        if n >= adultThreshold { return .adult }
        if n >= config.teenThreshold { return .teen }
        return .baby
    }

    /// Goal for a day that has no stored goal yet.
    /// The manual goal applies to adults only and is clamped to `minGoal...maxGoal`.
    public func goalForNewDay(stage: Stage, goalOverride: Int?) -> Int {
        switch stage {
        case .baby:
            return config.babyGoal
        case .teen:
            return config.teenGoal
        case .adult:
            guard let goalOverride else { return config.adultGoal }
            return clampGoal(goalOverride)
        }
    }

    func clampGoal(_ goal: Int) -> Int {
        min(max(goal, config.minGoal), config.maxGoal)
    }
}
