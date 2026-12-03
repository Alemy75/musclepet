import SwiftUI

/// Shows the onboarding until it is completed, then the home screen.
struct RootView: View {
    let store: ProgressStore
    let home: HomeModel
    @State private var onboardingDone: Bool

    init(store: ProgressStore, home: HomeModel) {
        self.store = store
        self.home = home
        _onboardingDone = State(initialValue: store.onboardingDone)
    }

    var body: some View {
        if onboardingDone {
            HomeView(model: home)
        } else {
            OnboardingView(model: OnboardingModel(store: store)) {
                onboardingDone = true
            }
        }
    }
}
