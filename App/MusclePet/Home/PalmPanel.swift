import SwiftUI

/// The bottom panel: today/yesterday, the palms of the chosen day, "+ palm" and undo;
/// from the teen stage also the glasses of water and "+ стакан" (plan 7).
struct PalmPanel: View {
    let model: HomeModel
    @State private var hideUndoTask: Task<Void, Never>?
    @AppStorage(SettingsModel.hapticsKey, store: AppGroup.defaults) private var hapticsEnabled = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var glow = false

    /// The panel never takes more than this; taller content (the largest text with water on an
    /// iPhone SE) scrolls inside the card, so the beaver always keeps its place above it.
    var maxHeight: CGFloat = .infinity

    /// The natural height of the content, measured in both layouts.
    @State private var contentHeight: CGFloat = 0

    var body: some View {
        Group {
            if contentHeight > maxHeight {
                ScrollView { measuredContent }
                    .frame(height: maxHeight)
            } else {
                measuredContent
            }
        }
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
        .sensoryFeedback(.impact(weight: .light), trigger: model.glassCount) { _, _ in hapticsEnabled }
        .animation(.easeInOut(duration: 0.2), value: model.undoVisible)
    }

    private var measuredContent: some View {
        content.onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
    }

    private var content: some View {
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
                    .accessibilityActions { undoAction }
                Spacer(minLength: 8)
                if model.undoVisible && model.canUndoLast {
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
            .accessibilityActions { undoAction }

            if model.waterUnlocked { waterRow }
        }
        .padding(14)
    }

    /// Undo without the 5-second button: a VoiceOver action on the count and on "+ palm".
    @ViewBuilder
    private var undoAction: some View {
        if model.canUndo {
            Button("Отменить последнюю ладонь") { model.undoPalm() }
        }
    }

    /// One icon per palm of the goal, plus any palms logged over the goal. Icons are up to
    /// 32 pt and shrink to fit (10 palms on a 375 pt phone), so the card never grows past the screen.
    /// Hidden from VoiceOver: the count next to it already says the same.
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
        // the goal is reached: a short warm glow (design §6.2)
        .scaleEffect(glow && !reduceMotion ? 1.08 : 1)
        .shadow(color: Color(red: 1.0, green: 0.83, blue: 0.43).opacity(glow ? 0.9 : 0), radius: glow ? 10 : 0)
        .accessibilityHidden(true)
        .onLongPressGesture {
            if model.canUndo { model.undoPalm() }
        }
        .onChange(of: model.trigger) { _, trigger in
            guard trigger?.animation == .celebrate else { return }
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(380))
                withAnimation(.easeOut(duration: 0.25)) { glow = true }
                try? await Task.sleep(for: .milliseconds(900))
                withAnimation(.easeIn(duration: 0.4)) { glow = false }
            }
        }
    }

    /// Glasses of the chosen day (plan 7): one icon per glass of the goal plus any over it,
    /// the count, and "+ стакан" — secondary to "+ ладонь": white with a water-coloured edge.
    private var waterRow: some View {
        VStack(spacing: 8) {
            // A fixed 28 pt row: icons shrink with the width (up to 15 glasses fit), never with
            // the height, so the row cannot collapse when the panel's height is tight.
            GeometryReader { geo in
                let count = CGFloat(max(model.selectedWaterGoal, model.selectedGlasses))
                let side = min(28, (geo.size.width - 4 * (count - 1)) / max(count, 1))
                HStack(spacing: 4) {
                    ForEach(0..<max(model.selectedWaterGoal, model.selectedGlasses), id: \.self) { index in
                        Image(index < model.selectedGlasses ? "icon-glass-full" : "icon-glass-empty")
                            .resizable()
                            .frame(width: side, height: side)
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height)
            }
            .frame(height: 28)
            .accessibilityHidden(true)
            .onLongPressGesture {
                if model.canUndoWater { model.undoGlass() }
            }

            ViewThatFits(in: .horizontal) {
                HStack {
                    glassesCount
                    Spacer(minLength: 8)
                    addGlassButton
                }
                VStack(alignment: .leading, spacing: 8) {
                    glassesCount
                    addGlassButton
                }
            }
        }
        .padding(.top, 4)
    }

    private var glassesCount: some View {
        Text("\(model.selectedGlasses) из \(model.selectedWaterGoal) стаканов")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Color.ink)
            .accessibilityIdentifier("glassesCount")
            .accessibilityActions { glassUndoAction }
    }

    private var addGlassButton: some View {
                Button {
                    model.addGlass()
                    scheduleHideUndo()
                } label: {
                    Text("+ стакан")
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .foregroundStyle(Color.ink)
                        .background(.white, in: Capsule())
                        .overlay(Capsule().stroke(Color.water, lineWidth: 2))
                }
                .buttonStyle(.plain)
                .disabled(!model.canLogWater)
                .opacity(model.canLogWater ? 1 : 0.5)
                .accessibilityLabel("Записать стакан воды, \(model.selectedGlasses) из \(model.selectedWaterGoal)")
                .accessibilityIdentifier("addGlass")
                .accessibilityActions { glassUndoAction }
    }

    @ViewBuilder
    private var glassUndoAction: some View {
        if model.canUndoWater {
            Button("Отменить последний стакан") { model.undoGlass() }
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
