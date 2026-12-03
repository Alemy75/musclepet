#if DEBUG
import SwiftUI

/// The "Отладка" section at the bottom of the settings (DEBUG builds only): time travel,
/// ready-made histories, the onboarding again and sample reminders.
struct DebugSection: View {
    let store: ProgressStore
    @State private var offset = DebugTools.timeOffset()

    var body: some View {
        Section {
            LabeledContent("Сдвиг времени", value: offsetText)
            HStack {
                button("+1 час", id: "debugPlusHour") { move(by: 3_600) }
                button("+1 день", id: "debugPlusDay") { move(by: 86_400) }
                button("Сбросить", id: "debugResetOffset") { move(by: -offset) }
            }
            .buttonStyle(.borderless)
            button("Записать 6 дней силы", id: "debugSeed6") { DebugTools.seed(store, strengthDays: 6) }
            button("Записать 29 дней силы", id: "debugSeed29") { DebugTools.seed(store, strengthDays: 29) }
            button("Показать знакомство", id: "debugShowOnboarding") { DebugTools.showOnboarding(store) }
            button("Напоминания через 5 секунд", id: "debugSampleReminders") {
                let name = store.name
                Task { await DebugTools.scheduleSampleReminders(name: name) }
            }
            button("Стереть всё", id: "debugWipe", role: .destructive) { DebugTools.wipe(store) }
        } header: {
            Text("Отладка")
        } footer: {
            Text("Только в отладочной сборке.")
        }
    }

    private var offsetText: String {
        let hours = Int(offset / 3_600)
        return hours == 0 ? "нет" : "\(hours > 0 ? "+" : "")\(hours) ч"
    }

    private func move(by seconds: TimeInterval) {
        offset += seconds
        DebugTools.setTimeOffset(offset)
    }

    private func button(_ title: LocalizedStringKey, id: String, role: ButtonRole? = nil,
                        action: @escaping () -> Void) -> some View {
        Button(title, role: role, action: action)
            .accessibilityIdentifier(id)
    }
}
#endif
