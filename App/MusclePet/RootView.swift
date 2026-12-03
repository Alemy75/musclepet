import SwiftUI

/// Shows the onboarding until it is completed, then the home screen.
struct RootView: View {
    let store: ProgressStore
    let home: HomeModel
    let reminders: ReminderScheduler?
    let analytics: AnalyticsSink
    @State private var onboardingDone: Bool

    init(store: ProgressStore, home: HomeModel, reminders: ReminderScheduler? = nil, analytics: AnalyticsSink = LogSink()) {
        self.store = store
        self.home = home
        self.reminders = reminders
        self.analytics = analytics
        _onboardingDone = State(initialValue: store.onboardingDone)
    }

    var body: some View {
        if onboardingDone {
            HomeView(model: home, reminders: reminders)
        } else {
            OnboardingView(model: OnboardingModel(store: store, analytics: analytics)) {
                onboardingDone = true
                // the system question about notifications comes right after "Начать"
                guard let reminders, !DebugLaunch.skipReminderPrompt else { return }
                Task { await reminders.requestPermissionIfNeeded() }
            }
        }
    }
}
