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

    /// Days where the palms reached that day's goal. Days "from the future"
    /// (device clock moved back) count too: they are real logged days.
    public func strengthDays(in days: [DayKey: DayLog]) -> Int {
        days.values.filter(isStrengthDay).count
    }

    /// Strength days strictly before `day`.
    public func strengthDays(in days: [DayKey: DayLog], before day: DayKey) -> Int {
        days.filter { $0.key < day && isStrengthDay($0.value) }.count
    }

    /// Goal of a specific day: the goal stored for it, or, for a day without a
    /// record (e.g. a back-filled yesterday), the goal the history before it implies.
    public func goalForDay(_ day: DayKey, days: [DayKey: DayLog], profile: ProfileState) -> Int {
        if let stored = days[day] { return stored.goal }
        let stageThen = max(profile.highestStage,
                            stage(forStrengthDays: strengthDays(in: days, before: day)))
        return goalForNewDay(stage: stageThen, goalOverride: profile.goalOverride)
    }

    /// Stage right now. Never below the highest stage already reached.
    public func currentStage(days: [DayKey: DayLog], profile: ProfileState) -> Stage {
        max(profile.highestStage, stage(forStrengthDays: strengthDays(in: days)))
    }

    private func isStrengthDay(_ log: DayLog) -> Bool {
        log.palms >= log.goal
    }
}
