/// Everything the screen needs to draw "today" in one value.
public struct ProgressSnapshot: Sendable, Equatable {
    public let today: DayKey
    public let todayPalms: Int
    public let todayGoal: Int
    public let strengthDays: Int
    public let stage: Stage
    public let mood: Mood
    public let pendingEvents: [PetEvent]

    public init(today: DayKey, todayPalms: Int, todayGoal: Int, strengthDays: Int,
                stage: Stage, mood: Mood, pendingEvents: [PetEvent]) {
        self.today = today
        self.todayPalms = todayPalms
        self.todayGoal = todayGoal
        self.strengthDays = strengthDays
        self.stage = stage
        self.mood = mood
        self.pendingEvents = pendingEvents
    }
}

/// One-shot beaver animations played right after logging a palm today.
/// Evolution is not here: it comes through `pendingEvents` so it is never missed.
public enum PetReaction: Sendable, Equatable {
    case eat
    case welcomeBack
    case celebrate
}

extension ProgressEngine {
    public func snapshot(today: DayKey, days: [DayKey: DayLog], profile: ProfileState) -> ProgressSnapshot {
        let todayGoal = goalForDay(today, today: today, days: days, profile: profile)
        return ProgressSnapshot(
            today: today,
            todayPalms: days[today]?.palms ?? 0,
            todayGoal: todayGoal,
            strengthDays: strengthDays(in: days),
            stage: currentStage(days: days, profile: profile),
            mood: mood(today: today, days: days, profile: profile, todayGoal: todayGoal),
            pendingEvents: pendingEvents(days: days, profile: profile)
        )
    }

    /// Palms can be added to today or yesterday only, up to `maxPalmsPerDay`.
    public func canLog(on day: DayKey, today: DayKey, days: [DayKey: DayLog]) -> Bool {
        isEditable(day, today: today) && (days[day]?.palms ?? 0) < config.maxPalmsPerDay
    }

    /// Palms can be removed from today or yesterday only, if there is one.
    public func canUndo(on day: DayKey, today: DayKey, days: [DayKey: DayLog]) -> Bool {
        isEditable(day, today: today) && (days[day]?.palms ?? 0) > 0
    }

    /// Animations for a palm logged today. Palms over the goal only get `.eat`:
    /// overeating is never rewarded.
    public func reactions(before: ProgressSnapshot, after: ProgressSnapshot) -> [PetReaction] {
        guard after.todayPalms > before.todayPalms else { return [] }
        var result: [PetReaction] = [.eat]
        if before.mood == .sleepy || before.mood == .sad {
            result.append(.welcomeBack)
        }
        if before.todayPalms < before.todayGoal && before.todayGoal <= after.todayPalms {
            result.append(.celebrate)
        }
        return result
    }

    /// Animations for a palm logged on `day` (today or a back-filled yesterday).
    /// A day boundary between the two snapshots (a tap right at 04:00) gives no reactions.
    public func reactionsForLog(on day: DayKey, before: ProgressSnapshot, after: ProgressSnapshot) -> [PetReaction] {
        guard before.today == after.today else { return [] }
        if day == after.today { return reactions(before: before, after: after) }
        var result: [PetReaction] = [.eat]
        let wasLonely = before.mood == .sleepy || before.mood == .sad
        let isBack = after.mood == .normal || after.mood == .happy
        if wasLonely && isBack { result.append(.welcomeBack) }
        return result
    }

    private func isEditable(_ day: DayKey, today: DayKey) -> Bool {
        day == today || day == today.adding(days: -1)
    }
}
