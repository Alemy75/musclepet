import MusclePetCore
import SwiftData
import SwiftUI
import UserNotifications

@main
struct MusclePetApp: App {
    private let container: ModelContainer
    private let store: ProgressStore
    private let reminders: ReminderScheduler
    private let analytics: AnalyticsSink
    private let notificationDelegate = NotificationDelegate()
    @State private var model: HomeModel
    @Environment(\.scenePhase) private var scenePhase

    init() {
        if DebugLaunch.resetData {
            ProgressStore.deletePersistentStore()
            DebugLaunch.resetSettings()
        }
        DebugLaunch.applyBeforeStore()
        AppGroup.adoptStandardValues(from: .standard, to: AppGroup.defaults, keys: [SettingsModel.hapticsKey])
        let container: ModelContainer
        let isFallback: Bool
        do {
            let url = StoreLocation.current
            do {
                try StoreLocation.moveLegacyStore(from: .applicationSupportDirectory, to: url)
            } catch {
                // the old store stays where it was and opens next time; nothing is lost
                ProgressStore.log.error("moving the store failed: \(String(describing: error), privacy: .public)")
            }
            container = try ProgressStore.makeContainer(at: url)
            isFallback = false
        } catch {
            // Never crash on launch, but never lose data silently either: log it, and the
            // home screen tells the user that logging won't be saved right now.
            ProgressStore.log.fault("store failed to open: \(String(describing: error), privacy: .public)")
            container = try! ProgressStore.makeContainer(at: nil)
            isFallback = true
        }
        let store = ProgressStore(context: container.mainContext, clock: ProgressStore.systemClock(),
                                  now: ProgressStore.systemNow, isFallback: isFallback)
        DebugLaunch.apply(to: store)
        let analytics = Analytics.makeSink()
        notificationDelegate.onOpen = { kind in analytics.send(.reminderOpened(kind)) }
        let reminders = ReminderScheduler(center: SystemNotificationCenter(), store: store,
                                          settings: { ReminderSettingsStore(defaults: AppGroup.defaults).load() })
        // reminders and the widget follow every change of the data (a log, an undo, a renamed beaver)
        store.didSave = {
            WidgetBridge.update(from: store)
            Task { await reminders.reschedule() }
        }
        UNUserNotificationCenter.current().delegate = notificationDelegate
        self.container = container
        self.store = store
        self.reminders = reminders
        self.analytics = analytics
        _model = State(initialValue: HomeModel(store: store, analytics: analytics))
    }

    var body: some Scene {
        WindowGroup {
            RootView(store: store, home: model, reminders: reminders, analytics: analytics)
                // the plan moves with the clock: back in the app, midnight, time-zone and DST changes
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
                    WidgetBridge.update(from: store)
                    Task { await reminders.reschedule() }
                }
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            analytics.send(.appOpen)
            WidgetBridge.update(from: store)
            Task {
                // Installs that finished onboarding before reminders existed are asked once here;
                // after any answer the system never shows the question again.
                if store.onboardingDone, !DebugLaunch.skipReminderPrompt {
                    await reminders.requestPermissionIfNeeded()
                }
                await reminders.reschedule()
            }
        }
    }
}
