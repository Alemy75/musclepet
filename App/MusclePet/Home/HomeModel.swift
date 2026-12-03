import Foundation
import MusclePetCore
import Observation

enum DayChoice {
    case today
    case yesterday
}

/// The full-screen evolution the user is about to see (design §6.3).
struct EvolutionMoment: Equatable {
    let from: Stage
    let to: Stage
    /// The goal from tomorrow on.
    let nextGoal: Int
}

/// State and actions of the home screen. Reads everything from `ProgressStore`,
/// asks the core what the beaver should feel and play, and never decides rules itself.
@MainActor
@Observable
final class HomeModel {
    let store: ProgressStore
    private let analytics: AnalyticsSink
    private let defaults: UserDefaults
    private static let strengthDaysSentKey = "analyticsStrengthDaysSent"

    private(set) var name = ""
    private(set) var strengthDays = 0
    /// The stage the user has already seen. A new stage appears only through the evolution screen.
    private(set) var displayStage: Stage = .baby
    private(set) var mood: Mood = .normal
    private(set) var dayChoice: DayChoice = .today
    private(set) var selectedPalms = 0
    private(set) var selectedGoal = 2
    private(set) var canLog = true
    private(set) var canUndo = false
    private(set) var undoVisible = false
    private(set) var trigger: PetTrigger?
    /// The app day the screen shows; changes at the 04:00 boundary.
    private(set) var today: DayKey
    /// Grows only when a palm is really logged: the haptic listens to it.
    private(set) var logCount = 0
    /// Set when an evolution is due; cleared by `finishEvolution()`.
    private(set) var evolution: EvolutionMoment?
    private(set) var askingCeiling = false
    private(set) var currentGoalForQuestion = 4

    init(store: ProgressStore, analytics: AnalyticsSink = LogSink(), defaults: UserDefaults = AppGroup.defaults) {
        self.analytics = analytics
        self.defaults = defaults
        self.store = store
        self.today = store.today
        refresh()                                        // the first frame shows real data
    }

    /// The saved data could not be opened: what is logged now will not survive a relaunch.
    var storageProblem: Bool { store.isFallback }

    /// Called on appear and on every return to the foreground. "Yesterday" is for a quick
    /// correction, so coming back always starts on today: lunch must never land in yesterday.
    /// How long the screen waits before the evolution or the ceiling question: long enough
    /// for the "goal reached" celebration after a log, nothing when the app just opened.
    private(set) var presentationDelay: Duration = .zero

    func onAppear() {
        presentationDelay = .zero
        dayChoice = .today
        undoVisible = false
        store.ensureDayRecord(for: store.today)
        refresh()
        presentPendingEvents()
    }

    func select(_ choice: DayChoice) {
        dayChoice = choice
        undoVisible = false
        refresh()
    }

    func addPalm() {
        let day = selectedDay(today: store.today)
        let before = store.snapshot()
        guard store.logPalm(on: day) else {
            refresh()
            return
        }
        logCount += 1
        analytics.send(.palmLogged(yesterday: dayChoice == .yesterday))
        if let log = store.days()[day], log.palms == log.goal { sendStrengthDay(day) }
        let after = store.snapshot()
        undoVisible = true
        refresh()
        let reactions = store.engine.reactionsForLog(on: day, before: before, after: after)
        let animation = Self.mostImportant(reactions)
        if let animation { trigger = PetTrigger(animation) }
        presentationDelay = animation == .celebrate ? .milliseconds(800) : .zero
        presentPendingEvents()
    }

    func undo() {
        if store.undoPalm(on: selectedDay(today: store.today)) { analytics.send(.palmUndone) }
        undoVisible = false
        refresh()
    }

    func hideUndo() {
        undoVisible = false
    }

    /// The user closed the evolution screen: every stage up to the new one counts as shown.
    func finishEvolution() {
        guard let moment = evolution else { return }
        for stage in Stage.allCases where stage > moment.from && stage <= moment.to {
            store.markShown(.evolved(to: stage))
        }
        evolution = nil
        presentationDelay = .zero                        // the question may follow the evolution at once
        analytics.send(.stageReached(moment.to))
        refresh()
        presentPendingEvents()                           // the ceiling question may be next
    }

    func answerCeiling(_ answer: CeilingAnswer) {
        store.answerCeiling(answer)
        analytics.send(.ceilingAnswer(answer))
        askingCeiling = false
        refresh()
    }

    /// The next moment the app day changes (the 04:00 boundary in the clock's time zone).
    /// Refreshes the screen when the app day changes at 04:00, for as long as the screen lives.
    /// The deadline is worked out again after every wake: a time-zone change can wake it early.
    func dayRefreshLoop(sleep: (Duration) async throws -> Void) async {
        while true {
            let seconds = max(0, nextDayBoundary().timeIntervalSince(store.currentDate)) + 1
            do {
                try await sleep(.seconds(Int(seconds.rounded(.up))))
            } catch {
                return                                   // cancelled: the screen went away
            }
            if store.today != today { onAppear() }
        }
    }

    func nextDayBoundary() -> Date {
        let next = store.today.adding(days: 1)
        let components = DateComponents(year: next.year, month: next.month, day: next.day, hour: store.clock.boundaryHour)
        // DayKey is a Gregorian date; the phone may use a Buddhist, Japanese or Persian calendar.
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = store.clock.calendar.timeZone
        return gregorian.date(from: components) ?? Date().addingTimeInterval(3600)
    }

    // MARK: Private

    /// Once per app day, even after undo and a new log; the last 7 days are remembered.
    private func sendStrengthDay(_ day: DayKey) {
        var sent = defaults.array(forKey: Self.strengthDaysSentKey) as? [Int] ?? []
        guard !sent.contains(day.number) else { return }
        analytics.send(.strengthDay)
        sent.append(day.number)
        defaults.set(Array(sent.suffix(7)), forKey: Self.strengthDaysSentKey)
    }

    private func selectedDay(today: DayKey) -> DayKey {
        dayChoice == .today ? today : today.adding(days: -1)
    }

    private func refresh() {
        let today = store.today                          // read once: a 04:00 crossing cannot mix two days
        let days = store.days()
        let profile = store.profile()
        let snapshot = store.engine.snapshot(today: today, days: days, profile: profile)
        let day = selectedDay(today: today)
        self.today = today
        name = store.name
        strengthDays = snapshot.strengthDays
        displayStage = profile.highestStage
        mood = snapshot.mood
        selectedPalms = days[day]?.palms ?? 0
        selectedGoal = store.engine.goalForDay(day, today: today, days: days, profile: profile)
        canLog = store.engine.canLog(on: day, today: today, days: days)
        canUndo = store.engine.canUndo(on: day, today: today, days: days)
    }

    /// One thing at a time: a due evolution first, the ceiling question only after it.
    private func presentPendingEvents() {
        guard evolution == nil else { return }
        let events = store.snapshot().pendingEvents
        let targets = events.compactMap { event -> Stage? in
            if case .evolved(let stage) = event { return stage }
            return nil
        }
        let profile = store.profile()
        if let highest = targets.max() {
            evolution = EvolutionMoment(from: profile.highestStage, to: highest,
                                        nextGoal: store.engine.goalForNewDay(stage: highest, goalOverride: profile.goalOverride))
            askingCeiling = false
            return
        }
        if events.contains(.askCeiling) {
            currentGoalForQuestion = store.engine.goalForNewDay(stage: .adult, goalOverride: profile.goalOverride)
            askingCeiling = true
        }
    }

    /// One tap plays one animation: celebrate > welcomeBack > eat. Evolution has its own screen.
    private static func mostImportant(_ reactions: [PetReaction]) -> PetAnimation? {
        if reactions.contains(.celebrate) { return .celebrate }
        if reactions.contains(.welcomeBack) { return .welcomeBack }
        if reactions.contains(.eat) { return .eat }
        return nil
    }
}
