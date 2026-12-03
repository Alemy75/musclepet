#if DEBUG
import SwiftUI

/// The "Отладка" section at the bottom of the settings (DEBUG builds only): time travel,
/// ready-made histories, the onboarding again and sample reminders.
struct DebugSection: View {
    let store: ProgressStore
    @State private var offset = DebugTools.timeOffset()
    /// An action that replaces the real history waits for a confirmation: the owner's
    /// everyday build on the phone is a Debug build with real records.
    @State private var pending: Destructive?

    private struct Destructive: Identifiable {
        let id = UUID()
        let title: LocalizedStringKey
        let confirm: LocalizedStringKey
        let run: () -> Void
    }

    var body: some View {
        Section {
            LabeledContent("Сдвиг времени", value: offsetText)
            HStack {
                button("+1 час", id: "debugPlusHour") { move(by: 3_600) }
                button("+1 день", id: "debugPlusDay") { move(by: 86_400) }
                button("Сбросить", id: "debugResetOffset") { move(by: -offset) }
            }
            .buttonStyle(.borderless)
            button("Записать 6 дней силы", id: "debugSeed6") {
                ask("Заменить историю 6 днями силы?", confirm: "Да, заменить") { DebugTools.seed(store, strengthDays: 6) }
            }
            button("Записать 29 дней силы", id: "debugSeed29") {
                ask("Заменить историю 29 днями силы?", confirm: "Да, заменить") { DebugTools.seed(store, strengthDays: 29) }
            }
            button("Показать знакомство", id: "debugShowOnboarding") { DebugTools.showOnboarding(store) }
            button("Открыть воду", id: "debugUnlockWater") {
                DebugTools.setUnlockWater(true)
                NotificationCenter.default.post(name: DebugTools.onboardingChanged, object: nil)
            }
            button("Записать воду до нормы", id: "debugFillWater") { DebugTools.fillWater(store) }
            button("Напоминания через 5 секунд", id: "debugSampleReminders") {
                let name = store.name
                Task { await DebugTools.scheduleSampleReminders(name: name) }
            }
            button("Стереть всё", id: "debugWipe", role: .destructive) {
                ask("Стереть все записи?", confirm: "Да, стереть") { DebugTools.wipe(store) }
            }
        } header: {
            Text("Отладка")
        } footer: {
            Text("Только в отладочной сборке.")
        }
        .confirmationDialog(pending?.title ?? "", isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }),
                            titleVisibility: .visible, presenting: pending) { action in
            Button(action.confirm, role: .destructive) { action.run() }
                .accessibilityIdentifier("debugConfirm")
            Button("Отмена", role: .cancel) {}
                .accessibilityIdentifier("debugCancel")
        } message: { _ in
            Text("Это не отменить.")
        }
    }

    private func ask(_ title: LocalizedStringKey, confirm: LocalizedStringKey, run: @escaping () -> Void) {
        pending = Destructive(title: title, confirm: confirm, run: run)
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
