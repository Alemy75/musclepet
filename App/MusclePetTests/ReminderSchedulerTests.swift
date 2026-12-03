import Foundation
import MusclePetCore
import Testing
import UserNotifications
@testable import MusclePet

/// A notification center that keeps requests in memory.
@MainActor
final class FakeNotificationCenter: NotificationCenterClient {
    var status: UNAuthorizationStatus
    var pending: [UNNotificationRequest] = []
    private(set) var permissionAsked = false

    init(status: UNAuthorizationStatus = .authorized) { self.status = status }

    func authorizationStatus() async -> UNAuthorizationStatus { status }
    func requestAuthorization() async -> Bool {
        permissionAsked = true
        status = .authorized
        return true
    }
    func pendingIdentifiers() async -> [String] { pending.map(\.identifier) }
    func add(_ request: UNNotificationRequest) async throws {
        pending.removeAll { $0.identifier == request.identifier }
        pending.append(request)
    }
    func removePending(_ ids: [String]) { pending.removeAll { ids.contains($0.identifier) } }

    var ids: Set<String> { Set(pending.map(\.identifier)) }
    func body(_ id: String) -> String? { pending.first { $0.identifier == id }?.content.body }
}

@MainActor
struct ReminderSchedulerTests {
    private func setup(_ time: String = "2026-12-03 09:00", status: UNAuthorizationStatus = .authorized,
                       settings: ReminderSettings = ReminderSettings())
        -> (ReminderScheduler, FakeNotificationCenter, ProgressStore, TestClock) {
        let clock = TestClock(at(time))
        let store = berlinStore(clock)
        let center = FakeNotificationCenter(status: status)
        return (ReminderScheduler(center: center, store: store, settings: { settings }), center, store, clock)
    }

    @Test func textsAreFriendly() {
        let day = DayKey(year: 2026, month: 12, day: 3)
        let parts = DateComponents(year: 2026, month: 12, day: 3, hour: 13)
        func text(_ kind: ReminderKind, _ left: Int = 0) -> String {
            ReminderTexts.body(PlannedReminder(kind: kind, day: day, fireAt: parts, palmsLeft: left), name: "Бобби")
        }
        #expect(text(.midday) == "Бобби проголодался. Как насчёт ладони белка на обед?")
        #expect(text(.evening, 2) == "Бобби ждёт ещё 2 ладони — и будет день силы")
        #expect(text(.evening, 1) == "Бобби ждёт ещё 1 ладонь — и будет день силы")
        #expect(text(.evening, 5) == "Бобби ждёт ещё 5 ладоней — и будет день силы")
        #expect(text(.missYou) == "Бобби скучает. Заглянешь?")
    }

    @Test func authorizedSchedulesPlanned() async {
        let (scheduler, center, _, _) = setup()
        await scheduler.reschedule()
        #expect(center.ids == [
            "reminder-midday-20261203", "reminder-evening-20261203",
            "reminder-midday-20261204", "reminder-evening-20261204",
            "reminder-midday-20261205", "reminder-evening-20261205",
            "reminder-missYou-20261210",
        ])
        #expect(center.body("reminder-evening-20261203") == "Бобби ждёт ещё 2 ладони — и будет день силы")
    }

    @Test func deniedSchedulesNothing() async throws {              // Review Focus 4
        let (scheduler, center, _, _) = setup(status: .denied)
        try await center.add(UNNotificationRequest(identifier: "reminder-midday-20261203",
                                                   content: UNMutableNotificationContent(), trigger: nil))
        await scheduler.reschedule()
        #expect(center.pending.isEmpty)
    }

    @Test func rescheduleRemovesStale() async {
        let (scheduler, center, store, clock) = setup()
        await scheduler.reschedule()
        clock.now = at("2026-12-03 10:00")
        log(store, 2)                                              // the goal is reached
        await scheduler.reschedule()
        #expect(!center.ids.contains { $0.hasSuffix("20261203") })
        #expect(center.ids.contains("reminder-evening-20261204"))
    }

    @Test func disabledClearsAll() async {
        let (scheduler, center, store, _) = setup()
        await scheduler.reschedule()
        let disabled = ReminderSettings(enabled: false)
        await ReminderScheduler(center: center, store: store, settings: { disabled }).reschedule()
        #expect(center.pending.isEmpty)
    }

    @Test func triggerFollowsPhoneTimeZone() async throws {         // Review Focus 5
        let (scheduler, center, _, _) = setup()
        await scheduler.reschedule()
        let midday = try #require(center.pending.first { $0.identifier == "reminder-midday-20261203" })
        let trigger = try #require(midday.trigger as? UNCalendarNotificationTrigger)
        #expect(trigger.dateComponents.timeZone == nil)
        #expect(trigger.dateComponents.hour == 13)
        #expect(!trigger.repeats)
    }

    @Test func permissionAskedOnlyOnce() async {
        let (scheduler, center, _, _) = setup(status: .notDetermined)
        await scheduler.requestPermissionIfNeeded()
        #expect(center.permissionAsked)
        #expect(center.ids.count == 7)                             // scheduled right after the "yes"
        let (again, denied, _, _) = setup(status: .denied)
        await again.requestPermissionIfNeeded()
        #expect(!denied.permissionAsked)
    }
}
