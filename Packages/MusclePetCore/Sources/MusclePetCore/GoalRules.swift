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

    /// Goal of a specific day.
    /// - A day with a record keeps the goal fixed at its start.
    /// - Today (or later) without a record is a new day: the current profile applies
    ///   (stage reached, manual goal).
    /// - A past day without a record (a back-filled yesterday) gets only what the
    ///   history before it implies: the goal of the previous recorded day, or the new
    ///   stage's default if a threshold was crossed in between. Today's stage or manual
    ///   goal never leaks backwards (design §5.2: changes apply from the next day).
    public func goalForDay(_ day: DayKey, today: DayKey, days: [DayKey: DayLog], profile: ProfileState) -> Int {
        if let stored = days[day] { return stored.goal }
        let stageByHistory = stage(forStrengthDays: strengthDays(in: days, before: day))
        if day >= today {
            return goalForNewDay(stage: max(profile.highestStage, stageByHistory),
                                 goalOverride: profile.goalOverride)
        }
        guard let previousDay = days.keys.filter({ $0 < day }).max(),
              let previous = days[previousDay] else {
            return goalForNewDay(stage: stageByHistory, goalOverride: nil)
        }
        let stageAtPrevious = stage(forStrengthDays: strengthDays(in: days, before: previousDay))
        return stageByHistory > stageAtPrevious
            ? goalForNewDay(stage: stageByHistory, goalOverride: nil)
            : previous.goal
    }

    /// Stage right now. Never below the highest stage already reached.
    public func currentStage(days: [DayKey: DayLog], profile: ProfileState) -> Stage {
        max(profile.highestStage, stage(forStrengthDays: strengthDays(in: days)))
    }

    private func isStrengthDay(_ log: DayLog) -> Bool {
        log.palms >= log.goal
    }
}
