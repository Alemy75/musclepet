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
    private(set) var step: OnboardingStep = .welcome
    var name: String

    init(store: ProgressStore) {
        self.store = store
        self.name = store.name
    }

    var canContinue: Bool {
        step != .name || ProgressStore.isValidName(name)
    }

    func next() {
        guard canContinue else { return }
        if step == .name { store.setName(name) }
        if let following = OnboardingStep(rawValue: step.rawValue + 1) { step = following }
    }

    func finish() {
        store.completeOnboarding()
    }
}
