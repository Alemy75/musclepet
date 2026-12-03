import MusclePetCore
import SwiftUI

/// The main screen: the lodge, the beaver on its rug, the name and strength days on top,
/// the palm panel at the bottom (design §6.2).
struct HomeView: View {
    let model: HomeModel
    var reminders: ReminderScheduler?
    @Environment(\.scenePhase) private var scenePhase
    @State private var panelTop: CGFloat = .infinity
    /// The full screen height: the palm panel takes at most 55% of it.
    @State private var screenHeight: CGFloat = 844
    @State private var hudBottom: CGFloat = 0
    /// The evolution on screen. It appears a moment after the model asks for it,
    /// so the beaver's "goal reached" celebration plays first.
    @State private var shownEvolution: EvolutionMoment?
    /// The ceiling question, shown after the same pause as the evolution.
    @State private var shownCeiling = false
    @State private var showCalendar = false
    @State private var showSettings = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The palm flying from the panel to the beaver after a log (one at a time).
    @State private var flightID: Int?
    @State private var flightLanded = false

    /// Lodge art is 390×844 pt; the beaver (260 pt wide) stands with its feet on the rug at (195, 600).
    private static let artSize = CGSize(width: 390, height: 844)
    private static let feet = CGPoint(x: 195, y: 600)
    private static let beaverWidth: CGFloat = 260
    /// The bottom of the shelf with the jar of nuts in the lodge art (Art/tools/scenes.mjs).
    private static let shelfBottom: CGFloat = 365
    /// Feet sit at 192/200 of the beaver art's height.
    private static let feetFraction: CGFloat = 192 / 200

    var body: some View {
        GeometryReader { geo in
            let scale = max(geo.size.width / Self.artSize.width, geo.size.height / Self.artSize.height)
            let origin = CGPoint(x: (geo.size.width - Self.artSize.width * scale) / 2,
                                 y: (geo.size.height - Self.artSize.height * scale) / 2)
            // On short screens or with large text the panel would cover the rug: then the beaver stands
            // just above the panel and, if needed, shrinks so it never runs under the name plate.
            let feetY = min(origin.y + Self.feet.y * scale, panelTop - 12)
            let fitsBetween = (feetY - (hudBottom + 8)) / Self.feetFraction
            let width = max(60, min(Self.beaverWidth * scale, fitsBetween))
            let beaverCenter = CGPoint(x: origin.x + Self.feet.x * scale, y: feetY - width * (Self.feetFraction - 0.5))
            let palmsRow = CGPoint(x: geo.size.width / 2, y: panelTop + 72)
            ZStack {
                Image("lodge")
                    .resizable()
                    .scaledToFill()
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
                    .accessibilityHidden(true)
                // the water bottle stands on the same floor line as the beaver, at the left wall, and
                // shrinks with the beaver on short screens (art: 64 of the 260 pt beaver). When the
                // beaver is lifted so high that the bottle would run into the shelf (art y 365), it is
                // left out: the panel still shows the glasses.
                let bottleWidth = width * 64 / Self.beaverWidth
                let bottleHeight = bottleWidth / WaterBottleView.aspect
                if model.waterUnlocked, feetY + 6 * scale - bottleHeight >= origin.y + Self.shelfBottom * scale {
                    WaterBottleView(level: model.barrelLevel)
                        .frame(width: bottleWidth, height: bottleHeight)
                        .position(x: origin.x + 50 * scale, y: feetY + 6 * scale - bottleHeight / 2)
                }
                PetView(stage: model.displayStage, mood: model.mood, trigger: model.trigger)
                    .accessibilityLabel(PetDescription.accessibilityLabel(name: model.name, stage: model.displayStage, mood: model.mood))
                    .frame(width: width, height: width)
                    .position(beaverCenter)
                    .accessibilityHidden(underEvolution)
                if flightID != nil {
                    Image("icon-palm-full")
                        .resizable()
                        .frame(width: 34, height: 34)
                        .scaleEffect(flightLanded ? 0.45 : 1)
                        .opacity(flightLanded ? 0 : 1)
                        .position(flightLanded ? beaverCenter : palmsRow)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
        }
        .ignoresSafeArea()
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { screenHeight = $0 }
        .overlay(alignment: .top) {
            hud.onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY } action: { hudBottom = $0 }
                .disabled(underEvolution)
                .accessibilityHidden(underEvolution)
        }
        .overlay(alignment: .bottom) {
            PalmPanel(model: model, maxHeight: screenHeight * 0.55)
                .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY } action: { panelTop = $0 }
                .disabled(underEvolution)
                .accessibilityHidden(underEvolution)
        }
        .overlay {
            if let moment = shownEvolution {
                EvolutionView(moment: moment, name: model.name, waterGoal: model.store.waterGoalForNewDay(),
                              onDone: model.finishEvolution)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: shownEvolution)
        .task(id: model.evolution) {
            guard let moment = model.evolution else {
                shownEvolution = nil
                return
            }
            try? await Task.sleep(for: model.presentationDelay)
            shownEvolution = moment
        }
        .task(id: model.askingCeiling) {
            guard model.askingCeiling else {
                shownCeiling = false
                return
            }
            try? await Task.sleep(for: model.presentationDelay)
            shownCeiling = true
        }
        .sheet(isPresented: Binding(get: { shownCeiling && model.askingCeiling && shownEvolution == nil }, set: { _ in })) {
            CeilingQuestionView(goal: model.currentGoalForQuestion, onAnswer: model.answerCeiling)
        }
        .sheet(isPresented: $showCalendar) {
            CalendarView(store: model.store)
        }
        .sheet(isPresented: $showSettings, onDismiss: model.onAppear) {
            SettingsView(model: SettingsModel(store: model.store, reminders: reminders))
        }
        .onAppear(perform: model.onAppear)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { model.onAppear() }
        }
        // midnight, daylight-saving and time-zone changes
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            model.onAppear()
        }
        // the app day changes at 04:00, even while the screen stays open
        .task { await model.dayRefreshLoop { try await Task.sleep(for: $0) } }
        .onChange(of: model.logCount) { _, count in flyPalm(count) }
    }

    /// Under the evolution screen nothing of the home screen is reachable: hidden from VoiceOver
    /// and disabled, so no palm can be logged blind.
    private var underEvolution: Bool { shownEvolution != nil }

    /// The logged palm flies from the panel into the beaver, then the beaver eats.
    private func flyPalm(_ id: Int) {
        guard !reduceMotion else { return }
        flightLanded = false
        flightID = id
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(20))       // let the palm appear at its start first
            withAnimation(.easeIn(duration: 0.45)) { flightLanded = true }
            try? await Task.sleep(for: .milliseconds(500))
            if flightID == id { flightID = nil }
        }
    }

    private var hud: some View {
        VStack(spacing: 8) {
            hudRow
            if model.storageProblem {
                Text("Не получилось открыть сохранённые записи. Сейчас ладони не сохранятся.")
                    .font(.footnote.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color.ink)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(.white, in: RoundedRectangle(cornerRadius: 14))
                    .padding(.horizontal, 16)
            }
        }
    }

    private var hudRow: some View {
        HStack {
            Button { showCalendar = true } label: {
                Image("icon-calendar")
                    .resizable()
                    .frame(width: 22, height: 22)
                    .padding(8)
                    .background(.white, in: Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Календарь")
            .accessibilityIdentifier("openCalendar")
            Spacer()
            // Tapping the name plate opens the settings (design §6.2: no separate gear icon).
            Button { showSettings = true } label: {
                HStack(spacing: 6) {
                    Text("\(model.name) · \(model.strengthDays)")
                        .font(.subheadline.weight(.bold))
                    Image("icon-strength-day")
                        .resizable()
                        .frame(width: 22, height: 22)
                        .accessibilityHidden(true)
                }
                .foregroundStyle(Color.ink)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(.white, in: Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(model.name), дней силы: \(model.strengthDays)")
            .accessibilityHint("Открыть настройки")
            .accessibilityIdentifier("hud")
        }
        .padding(.horizontal, 16)
        .padding(.top, 4)
    }
}
