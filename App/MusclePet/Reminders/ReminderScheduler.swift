import Foundation
import MusclePetCore
import UserNotifications

/// Keeps the system's pending reminders equal to what the core plans (design §7).
/// Runs on every save, on every return to the app, on time changes and on settings changes.
@MainActor
final class ReminderScheduler {
    private static let prefix = "reminder-"
    private let center: NotificationCenterClient
    private let store: ProgressStore
    private let settings: () -> ReminderSettings
    /// Runs one after another: a later run must never be overtaken by an earlier one.
    private var last: Task<Void, Never>?

    init(center: NotificationCenterClient, store: ProgressStore, settings: @escaping () -> ReminderSettings) {
        self.center = center
        self.store = store
        self.settings = settings
    }

    func reschedule() async {
        let previous = last
        let run = Task { [weak self] in
            await previous?.value
            await self?.apply()
        }
        last = run
        await run.value
    }

    /// Asks once (at the end of onboarding); never again after a "no".
    func requestPermissionIfNeeded() async {
        guard await center.authorizationStatus() == .notDetermined else { return }
        _ = await center.requestAuthorization()
        await reschedule()
    }

    /// `true` when the user turned notifications off for the app in the iPhone settings.
    func notificationsDenied() async -> Bool {
        await center.authorizationStatus() == .denied
    }

    private func apply() async {
        let ours = await center.pendingIdentifiers().filter { $0.hasPrefix(Self.prefix) }
        let status = await center.authorizationStatus()
        guard [.authorized, .provisional, .ephemeral].contains(status) else {
            center.removePending(ours)
            return
        }
        let planned = store.engine.reminders(now: store.currentDate, clock: store.clock, days: store.days(),
                                             profile: store.profile(), settings: settings())
        let keep = Set(planned.map(\.id))
        center.removePending(ours.filter { !keep.contains($0) })
        let name = store.name
        for reminder in planned {
            do {
                try await center.add(request(for: reminder, name: name))
            } catch {
                ProgressStore.log.error("reminder not scheduled: \(String(describing: error), privacy: .public)")
            }
        }
    }

    private func request(for reminder: PlannedReminder, name: String) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.body = ReminderTexts.body(reminder, name: name)
        content.sound = .default
        content.userInfo = ["kind": reminder.kind.rawValue]
        // No time zone in the components: it fires by the phone's clock, wherever the phone is.
        let trigger = UNCalendarNotificationTrigger(dateMatching: reminder.fireAt, repeats: false)
        return UNNotificationRequest(identifier: reminder.id, content: content, trigger: trigger)
    }
}
