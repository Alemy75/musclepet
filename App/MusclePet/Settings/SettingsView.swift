import SwiftUI

/// Settings, opened by tapping the beaver's name plate (design §6.5).
struct SettingsView: View {
    @State var model: SettingsModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Бобёр") {
                    TextField("Имя", text: $model.name)
                        .submitLabel(.done)
                        .onSubmit(model.saveName)
                        .accessibilityIdentifier("settingsName")
                }
                Section("Норма") {
                    if model.canEditGoal {
                        HStack {
                            Text(PalmWords.perDay(model.goal))
                            Spacer()
                            stepButton("−", delta: -1, id: "settingsGoalDown", label: "Меньше")
                            stepButton("+", delta: 1, id: "settingsGoalUp", label: "Больше")
                        }
                    } else {
                        Text("Откроется, когда бобёр вырастет")
                            .foregroundStyle(.secondary)
                    }
                }
                Section("Отклик") {
                    Toggle("Вибрация при записи", isOn: $model.hapticsEnabled)
                        .accessibilityIdentifier("settingsHaptics")
                }
                Section("Подсказки") {
                    NavigationLink("Что такое ладонь") {
                        ScrollView { PalmGuideView().padding(24) }
                            .background(Color(red: 1.0, green: 0.914, blue: 0.863))
                            .navigationTitle("Что такое ладонь")
                    }
                }
            }
            .navigationTitle("Настройки")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") {
                        model.saveName()
                        dismiss()
                    }
                    .accessibilityIdentifier("settingsDone")
                }
            }
        }
        .tint(Color.accentCoral)
        .onDisappear(perform: model.saveName)
    }

    private func stepButton(_ title: String, delta: Int, id: String, label: LocalizedStringKey) -> some View {
        Button { model.changeGoal(by: delta) } label: {
            Text(title)
                .font(.title3.bold())
                .frame(width: 40, height: 36)
                .background(Color.accentCoral.opacity(0.15), in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityIdentifier(id)
    }
}
