import MusclePetCore

/// Reminder texts (design §7). Always friendly. The name stays in the nominative case:
/// it can be any word, and Russian cases cannot be built for an arbitrary name.
enum ReminderTexts {
    static func body(_ reminder: PlannedReminder, name: String) -> String {
        switch reminder.kind {
        case .midday:
            String(localized: "\(name) проголодался. Как насчёт ладони белка на обед?")
        case .evening:
            String(localized: "\(name) ждёт ещё \(PalmWords.count(reminder.palmsLeft)) — и будет день силы")
        case .missYou:
            String(localized: "\(name) скучает. Заглянешь?")
        }
    }
}
