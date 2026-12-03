import Foundation
import MusclePetCore
import Observation

enum DayChoice {
    case today
    case yesterday
}

/// State and actions of the home screen. Reads everything from `ProgressStore`,
/// asks the core what the beaver should feel and play, and never decides rules itself.
@MainActor
@Observable
final class HomeModel {
    private let store: ProgressStore

    private(set) var name = ""
    private(set) var strengthDays = 0
    /// The stage the user has already seen. A new stage appears only through its evolution animation.
    private(set) var displayStage: Stage = .baby
    private(set) var mood: Mood = .normal
    private(set) var dayChoice: DayChoice = .today
    private(set) var selectedPalms = 0
    private(set) var selectedGoal = 2
    private(set) var canLog = true
    private(set) var canUndo = false
    private(set) var undoVisible = false
    private(set) var trigger: PetTrigger?

    init(store: ProgressStore) {
        self.store = store
    }

    /// The saved data could not be opened: what is logged now will not survive a relaunch.
    var storageProblem: Bool { store.isFallback }

    /// Called on appear and on every return to the foreground. "Yesterday" is for a quick
    /// correction, so coming back always starts on today: lunch must never land in yesterday.
    func onAppear() {
        dayChoice = .today
        undoVisible = false
        store.ensureDayRecord(for: store.today)
        refresh()
        playPendingEvolutions()
    }

    func select(_ choice: DayChoice) {
        dayChoice = choice
        undoVisible = false
        refresh()
    }

    func addPalm() {
        let day = selectedDay
        let before = store.snapshot()
        guard store.logPalm(on: day) else {
            refresh()
            return
        }
        let after = store.snapshot()
        undoVisible = true
        refresh()
        if playPendingEvolutions() { return }
        let reactions = store.engine.reactionsForLog(on: day, before: before, after: after)
        if let animation = Self.mostImportant(reactions) {
            trigger = PetTrigger(animation)
        }
    }

    func undo() {
        store.undoPalm(on: selectedDay)
        undoVisible = false
        refresh()
    }

    func hideUndo() {
        undoVisible = false
    }

    // MARK: Private

    private var selectedDay: DayKey {
        dayChoice == .today ? store.today : store.today.adding(days: -1)
    }

    private func refresh() {
        let days = store.days()
        let profile = store.profile()
        let snapshot = store.engine.snapshot(today: store.today, days: days, profile: profile)
        let day = selectedDay
        name = store.name
        strengthDays = snapshot.strengthDays
        displayStage = profile.highestStage
        mood = snapshot.mood
        selectedPalms = days[day]?.palms ?? 0
        selectedGoal = store.engine.goalForDay(day, today: store.today, days: days, profile: profile)
        canLog = store.engine.canLog(on: day, today: store.today, days: days)
        canUndo = store.engine.canUndo(on: day, today: store.today, days: days)
    }

    /// Marks every pending evolution as shown and plays one animation to the highest stage.
    @discardableResult
    private func playPendingEvolutions() -> Bool {
        let targets = store.snapshot().pendingEvents.compactMap { event -> Stage? in
            if case .evolved(let stage) = event { return stage }
            return nil
        }
        guard let highest = targets.max() else { return false }
        for stage in targets { store.markShown(.evolved(to: stage)) }
        refresh()
        trigger = PetTrigger(.evolve(to: highest))
        return true
    }

    /// One tap plays one animation: evolve > celebrate > welcomeBack > eat.
    private static func mostImportant(_ reactions: [PetReaction]) -> PetAnimation? {
        if reactions.contains(.celebrate) { return .celebrate }
        if reactions.contains(.welcomeBack) { return .welcomeBack }
        if reactions.contains(.eat) { return .eat }
        return nil
    }
}
