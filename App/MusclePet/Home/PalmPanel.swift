import SwiftUI

extension Color {
    /// Warm brown text on light panels (visual-style palette).
    static let ink = Color(red: 0.478, green: 0.294, blue: 0.227)
    /// Accent coral of the "+ palm" button.
    static let accentCoral = Color(red: 1.0, green: 0.541, blue: 0.396)
}

/// The bottom panel: today/yesterday, the palms of the chosen day, "+ palm" and undo.
struct PalmPanel: View {
    let model: HomeModel
    @State private var hideUndoTask: Task<Void, Never>?
    @AppStorage(SettingsModel.hapticsKey) private var hapticsEnabled = true

    var body: some View {
        VStack(spacing: 10) {
            Picker("День", selection: Binding(get: { model.dayChoice }, set: { model.select($0) })) {
                Text("Сегодня").tag(DayChoice.today)
                Text("Вчера").tag(DayChoice.yesterday)
            }
            .pickerStyle(.segmented)

            palmsRow

            HStack {
                Text("\(model.selectedPalms) из \(model.selectedGoal) ладоней")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.ink)
                    .accessibilityIdentifier("palmsCount")
                Spacer(minLength: 8)
                if model.undoVisible && model.canUndo {
                    Button(action: model.undo) {
                        HStack(spacing: 4) {
                            Image("icon-undo").resizable().frame(width: 20, height: 20)
                            Text("Отменить").font(.subheadline.weight(.semibold))
                        }
                        .foregroundStyle(Color.ink)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("undo")
                    .transition(.opacity)
                }
            }

            Button {
                model.addPalm()
                scheduleHideUndo()
            } label: {
                Text("+ ладонь")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .foregroundStyle(.white)
                    .background(Color.accentCoral, in: RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain)
            .disabled(!model.canLog)
            .opacity(model.canLog ? 1 : 0.5)
            .accessibilityLabel("Записать ладонь белка, \(model.selectedPalms) из \(model.selectedGoal)")
            .accessibilityIdentifier("addPalm")
        }
        .padding(14)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("panel")
        .background {
            // the shadow belongs to the card only, never to its text and icons
            RoundedRectangle(cornerRadius: 22)
                .fill(.white)
                .shadow(color: Color.ink.opacity(0.12), radius: 0, y: 2)
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 8)
        // only a real log tap, never a launch or a day switch; off when the user turned it off
        .sensoryFeedback(.impact(weight: .light), trigger: model.logCount) { _, _ in hapticsEnabled }
        .animation(.easeInOut(duration: 0.2), value: model.undoVisible)
    }

    /// One icon per palm of the goal, plus any palms logged over the goal. Icons are up to
    /// 32 pt and shrink to fit (10 palms on a 375 pt phone), so the card never grows past the screen.
    private var palmsRow: some View {
        HStack(spacing: 4) {
            ForEach(0..<max(model.selectedGoal, model.selectedPalms), id: \.self) { index in
                Image(index < model.selectedPalms ? "icon-palm-full" : "icon-palm-empty")
                    .resizable()
                    .aspectRatio(1, contentMode: .fit)
                    .frame(maxWidth: 32)
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(model.selectedPalms) из \(model.selectedGoal) ладоней")
        .onLongPressGesture {
            if model.canUndo { model.undo() }
        }
    }

    private func scheduleHideUndo() {
        hideUndoTask?.cancel()
        hideUndoTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled else { return }
            model.hideUndo()
        }
    }
}
