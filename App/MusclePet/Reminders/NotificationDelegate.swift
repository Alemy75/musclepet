import Foundation
import MusclePetCore
import UserNotifications

/// Reminders stay quiet while the app is open; a tapped one opens the app where the user left it.
///
/// The system may call these methods on a background thread, and UIKit aborts if their
/// completion handlers run there (it did with the `async` variants: a tap crashed the app).
/// So both answer through the completion handler, the tap on the main thread.
final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    /// Called on the main thread with the kind of a tapped reminder (analytics).
    var onOpen: (@MainActor @Sendable (ReminderKind) -> Void)?

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let kind = (response.notification.request.content.userInfo["kind"] as? String).flatMap(ReminderKind.init(rawValue:))
        let open = onOpen
        nonisolated(unsafe) let done = completionHandler
        DispatchQueue.main.async {
            MainActor.assumeIsolated {
                if let kind { open?(kind) }
            }
            done()
        }
    }
}
