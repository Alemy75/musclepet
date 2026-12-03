import Foundation
import MusclePetCore
@testable import MusclePet

func calendar(_ timeZone: String) -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: timeZone)!
    return calendar
}

/// Wall-clock time like "2026-12-03 12:00" in the given time zone.
func at(_ s: String, _ timeZone: String = "Europe/Berlin") -> Date {
    let formatter = DateFormatter()
    formatter.calendar = calendar(timeZone)
    formatter.timeZone = TimeZone(identifier: timeZone)
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.dateFormat = "yyyy-MM-dd HH:mm"
    return formatter.date(from: s)!
}

/// A clock the test moves by hand.
@MainActor
final class TestClock {
    var now: Date
    init(_ now: Date) { self.now = now }
}

@MainActor
func berlinStore(_ clock: TestClock) -> ProgressStore {
    ProgressStore.inMemory(clock: DayClock(calendar: calendar("Europe/Berlin")), now: { clock.now },
                           waterDefaults: freshDefaults())
}

/// Logs `count` palms on the store's current day.
@MainActor
func log(_ store: ProgressStore, _ count: Int) {
    for _ in 0..<count { store.logPalm(on: store.today) }
}

/// Keeps every analytics event instead of sending it.
@MainActor
final class RecordingSink: AnalyticsSink {
    private(set) var events: [AnalyticsEvent] = []
    func send(_ event: AnalyticsEvent) { events.append(event) }
}

func freshDefaults() -> UserDefaults {
    UserDefaults(suiteName: "tests-\(UUID().uuidString)")!
}
