import Foundation
import Observation

enum OnboardingStep: Int, CaseIterable {
    case welcome, name, palm, start
}

/// The first launch (design §6.1). The name is saved when the user leaves the name step,
/// so an interrupted onboarding keeps it; completion is stored only at the very end.
@MainActor
@Observable
final class OnboardingModel {
    private let store: ProgressStore
    private let analytics: AnalyticsSink
    private(set) var step: OnboardingStep = .welcome
    /// A valid name is saved as it is typed, so it survives the app being closed on this step.
    var name: String {
        didSet { if step == .name { store.setName(name) } }
    }

    init(store: ProgressStore, analytics: AnalyticsSink = LogSink()) {
        self.store = store
        self.analytics = analytics
        self.name = store.name
    }

    /// Over 20 characters: "Дальше" stays off, and the screen says why.
    var nameTooLong: Bool { name.trimmingCharacters(in: .whitespacesAndNewlines).count > 20 }

    var canContinue: Bool {
        step != .name || ProgressStore.isValidName(name)
    }

    func next() {
        guard canContinue else { return }
        if step == .name { store.setName(name) }
        if let following = OnboardingStep(rawValue: step.rawValue + 1) { step = following }
    }

    func finish() {
        analytics.send(.onboardingCompleted)
        store.completeOnboarding()
    }
}
