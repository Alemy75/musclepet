/// One-time moments the app shows to the user (evolution screen, ceiling question).
public enum PetEvent: Sendable, Equatable {
    case evolved(to: Stage)
    case askCeiling
}

/// Answers to "How is your goal?" (design §5.5).
public enum CeilingAnswer: Sendable {
    case justRight
    case more
    case harder
}

extension ProgressEngine {
    /// Events that are due and not shown yet: evolutions in ascending stage order,
    /// then the ceiling question.
    public func pendingEvents(days: [DayKey: DayLog], profile: ProfileState) -> [PetEvent] {
        let stage = currentStage(days: days, profile: profile)
        var events: [PetEvent] = []
        for target in [Stage.teen, .adult] where stage >= target {
            if !profile.shownEvents.contains(Self.shownEvent(forEvolutionTo: target)) {
                events.append(.evolved(to: target))
            }
        }
        if shouldAskCeiling(stage: stage, days: days, profile: profile) {
            events.append(.askCeiling)
        }
        return events
    }

    public func markShown(_ event: PetEvent, profile: ProfileState) -> ProfileState {
        var updated = profile
        switch event {
        case .evolved(let stage):
            updated.shownEvents.insert(Self.shownEvent(forEvolutionTo: stage))
            updated.highestStage = max(updated.highestStage, stage)
        case .askCeiling:
            updated.shownEvents.insert(.ceilingQuestion)
        }
        return updated
    }

    public func applyCeilingAnswer(_ answer: CeilingAnswer, profile: ProfileState) -> ProfileState {
        let delta: Int
        switch answer {
        case .justRight: delta = 0
        case .more: delta = 1
        case .harder: delta = -1
        }
        var updated = markShown(.askCeiling, profile: profile)
        updated.goalOverride = clampGoal(config.adultGoal + delta)
        return updated
    }

    /// Manual goal from settings: adults only, clamped to `minGoal...maxGoal`.
    public func setManualGoal(_ goal: Int, days: [DayKey: DayLog], profile: ProfileState) -> ProfileState? {
        guard currentStage(days: days, profile: profile) == .adult else { return nil }
        var updated = profile
        updated.goalOverride = clampGoal(goal)
        return updated
    }

    private func shouldAskCeiling(stage: Stage, days: [DayKey: DayLog], profile: ProfileState) -> Bool {
        guard stage == .adult,
              profile.goalOverride == nil,
              !profile.shownEvents.contains(.ceilingQuestion) else { return false }
        let daysAtCeiling = days.values.filter { $0.goal == config.adultGoal && $0.palms >= $0.goal }.count
        return daysAtCeiling >= config.ceilingQuestionAfter
    }

    private static func shownEvent(forEvolutionTo stage: Stage) -> ShownEvent {
        stage == .adult ? .evolvedToAdult : .evolvedToTeen
    }
}
