import MusclePetCore
import UserNotifications

/// Reminders stay quiet while the app is open, and a tapped one simply opens the app
/// (the home screen is always where it lands).
final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    /// Called with the kind of a tapped reminder (analytics, plan 4 task 5).
    var onOpen: (@MainActor (ReminderKind) -> Void)?

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification)
        async -> UNNotificationPresentationOptions {
        []
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        guard let raw = response.notification.request.content.userInfo["kind"] as? String,
              let kind = ReminderKind(rawValue: raw) else { return }
        await onOpen?(kind)
    }
}
