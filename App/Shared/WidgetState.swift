import Foundation
import MusclePetCore

/// One day as the widget shows it.
struct WidgetDay: Codable, Equatable, Sendable {
    /// The app day as `yyyymmdd`.
    let day: Int
    /// When the day starts (04:00 by the phone's clock).
    let startsAt: Date
    let stage: Stage
    let mood: Mood
    let palms: Int
    let goal: Int
    /// Glasses of water and the water goal (plan 7); `nil` while water is closed and in files
    /// written before plan 7.
    var glasses: Int? = nil
    var waterGoal: Int? = nil
}

/// What the widget shows (design §6.6). The app writes it after every change; the widget only
/// reads it and never opens the store. Today plus three days "if nothing is logged", so the
/// widget turns to 0 palms and a sleepy beaver on its own after 04:00.
struct WidgetState: Codable, Equatable, Sendable {
    static let daysAhead = 3

    let name: String
    let days: [WidgetDay]

    static let placeholder = WidgetState(
        name: String(localized: "Бобби"),
        days: [WidgetDay(day: 0, startsAt: .distantPast, stage: .baby, mood: .normal, palms: 0, goal: 2)]
    )

    /// `stage` is the stage already shown in the app (`highestStage`), never one the beaver
    /// reached but has not celebrated yet.
    /// `water` is the water day logs when water is open (otherwise `nil`), `newWaterGoal` the goal
    /// a new day would get.
    static func make(name: String, today: DayKey, days: [DayKey: DayLog], profile: ProfileState,
                     engine: ProgressEngine, clock: DayClock,
                     water: [DayKey: DayLog]? = nil, newWaterGoal: Int = 6) -> WidgetState {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = clock.calendar.timeZone
        let todayGoal = days[today]?.goal ?? engine.goalForDay(today, today: today, days: days, profile: profile)
        let newDayGoal = engine.goalForNewDay(stage: engine.currentStage(days: days, profile: profile),
                                              goalOverride: profile.goalOverride)
        let entries = (0...daysAhead).map { offset in
            let day = today.adding(days: offset)
            let palms = offset == 0 ? days[today]?.palms ?? 0 : 0
            let goal = offset == 0 ? todayGoal : newDayGoal
            let start = gregorian.date(from: DateComponents(year: day.year, month: day.month, day: day.day,
                                                            hour: clock.boundaryHour)) ?? .distantPast
            return WidgetDay(day: day.number, startsAt: start, stage: profile.highestStage,
                             mood: engine.mood(today: day, days: days, profile: profile, todayGoal: goal),
                             palms: palms, goal: goal,
                             glasses: water.map { offset == 0 ? $0[today]?.palms ?? 0 : 0 },
                             waterGoal: water.map { offset == 0 ? $0[today]?.goal ?? newWaterGoal : newWaterGoal })
        }
        return WidgetState(name: name, days: entries)
    }

    /// The timeline: the day going on at `now`, then each later day at its start.
    /// Past the last day the widget keeps showing it.
    func entries(now: Date) -> [(date: Date, day: WidgetDay)] {
        guard let currentIndex = days.lastIndex(where: { $0.startsAt <= now }) ?? days.indices.first else { return [] }
        return [(now, days[currentIndex])] + days[(currentIndex + 1)...].map { ($0.startsAt, $0) }
    }
}

/// `widget-state.json` in the App Group container.
struct WidgetStateFile {
    let directory: URL
    private var url: URL { directory.appending(path: "widget-state.json") }

    func write(_ state: WidgetState) throws {
        try JSONEncoder().encode(state).write(to: url, options: .atomic)
    }

    func read() -> WidgetState? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(WidgetState.self, from: data)
    }
}
