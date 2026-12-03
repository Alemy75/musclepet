extension ProgressEngine {
    /// Mood of the beaver (design §5.6). A missed day is a day without a single
    /// palm, not a day below the goal: someone who eats a little protein every day
    /// never sees a sleepy beaver. The creation day is never counted as missed.
    public func mood(today: DayKey, days: [DayKey: DayLog], profile: ProfileState, todayGoal: Int) -> Mood {
        let todayPalms = days[today]?.palms ?? 0
        if todayPalms >= todayGoal { return .happy }
        if todayPalms > 0 { return .normal }
        if profile.createdDay >= today.adding(days: -1) { return .normal }

        // Only "0, 1 or 2+ missed days" matters, so two steps back are enough.
        var missed = 0
        var day = today.adding(days: -1)
        while missed < 2, day > profile.createdDay, (days[day]?.palms ?? 0) == 0 {
            missed += 1
            day = day.adding(days: -1)
        }
        switch missed {
        case 0: return .normal
        case 1: return .sleepy
        default: return .sad
        }
    }
}
