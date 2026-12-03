import MusclePetCore
import SwiftUI

/// Settings, opened by tapping the beaver's name plate (design §6.5).
struct SettingsView: View {
    @State var model: SettingsModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Имя", text: $model.name)
                        .submitLabel(.done)
                        .onSubmit(model.saveName)
                        .accessibilityIdentifier("settingsName")
                } header: {
                    Text("Бобёр")
                } footer: {
                    if model.nameTooLong {
                        Text("Не больше 20 символов")
                    }
                }
                Section("Норма") {
                    if model.canEditGoal {
                        HStack {
                            Text(PalmWords.perDay(model.goal))
                            Spacer()
                            stepButton("−", id: "settingsGoalDown", label: "Меньше") { model.changeGoal(by: -1) }
                            stepButton("+", id: "settingsGoalUp", label: "Больше") { model.changeGoal(by: 1) }
                        }
                        if model.goalChanged {
                            Text("С завтрашнего дня")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        Text("Откроется, когда бобёр вырастет")
                            .foregroundStyle(.secondary)
                    }
                }
                Section {
                    Toggle("Напоминать", isOn: $model.remindersEnabled)
                        .accessibilityIdentifier("settingsReminders")
                    if model.remindersEnabled {
                        DatePicker("Днём", selection: time(\.midday), displayedComponents: .hourAndMinute)
                            .accessibilityIdentifier("settingsMidday")
                        DatePicker("Вечером", selection: time(\.evening), displayedComponents: .hourAndMinute)
                            .accessibilityIdentifier("settingsEvening")
                    }
                } header: {
                    Text("Напоминания")
                } footer: {
                    if model.notificationsDenied {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Уведомления выключены в настройках iPhone")
                            Button("Открыть настройки") {
                                if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                                    UIApplication.shared.open(url)
                                }
                            }
                        }
                    }
                }
                if model.waterUnlocked {
                    Section("Вода") {
                        HStack {
                            Text(WaterWords.perDay(model.waterGoal))
                            Spacer()
                            stepButton("−", id: "settingsWaterDown", label: "Меньше воды") { model.changeWaterGoal(by: -1) }
                            stepButton("+", id: "settingsWaterUp", label: "Больше воды") { model.changeWaterGoal(by: 1) }
                        }
                        if model.waterGoalChanged {
                            Text("С завтрашнего дня")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                Section("Отклик") {
                    Toggle("Вибрация при записи", isOn: $model.hapticsEnabled)
                        .accessibilityIdentifier("settingsHaptics")
                }
                Section("Подсказки") {
                    NavigationLink("Что такое ладонь") {
                        ScrollView { PalmGuideView().padding(24) }
                            .background(Color.lodgeWall)
                            .navigationTitle("Что такое ладонь")
                    }
                }
                #if DEBUG
                DebugSection(store: model.store)
                #endif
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
        .task { await model.refreshPermission() }
    }

    /// A reminder time as the `Date` a time picker wants (only hour and minute matter).
    private func time(_ keyPath: ReferenceWritableKeyPath<SettingsModel, ReminderTime>) -> Binding<Date> {
        Binding {
            let value = model[keyPath: keyPath]
            return Calendar.current.date(from: DateComponents(year: 2001, month: 1, day: 1,
                                                              hour: value.hour, minute: value.minute)) ?? .now
        } set: { date in
            let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
            model[keyPath: keyPath] = ReminderTime(hour: parts.hour ?? 0, minute: parts.minute ?? 0)
        }
    }

    private func stepButton(_ title: String, id: String, label: LocalizedStringKey,
                            action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.title3.bold())
                .frame(minWidth: 44, minHeight: 44)
                .background(Color.accentCoral.opacity(0.15), in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityIdentifier(id)
    }
}
