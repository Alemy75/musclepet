import MusclePetCore
import SwiftUI

/// The full-screen evolution moment (design §6.3): soft rays, confetti in the app's style,
/// the beaver growing from the old stage to the new one, and the new goal from tomorrow.
struct EvolutionView: View {
    let moment: EvolutionMoment
    let name: String
    /// The water goal announced when the evolution opens water.
    var waterGoal = 6
    let onDone: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var trigger: PetTrigger?

    var body: some View {
        ZStack {
            Color.lodgeWall.ignoresSafeArea()
            if !reduceMotion {
                RaysView().ignoresSafeArea().accessibilityHidden(true)
                ConfettiView().ignoresSafeArea().allowsHitTesting(false).accessibilityHidden(true)
            }
            VStack(spacing: 16) {
                // Usual text sizes: the message sits centred. Large text on a small phone: it scrolls,
                // never squeezes the beaver or cuts the words, and "Ура!" stays in reach below.
                ViewThatFits(in: .vertical) {
                    message
                    ScrollView { message }
                        .scrollBounceBehavior(.basedOnSize)
                }
                .frame(maxHeight: .infinity)
                Button(action: onDone) {
                    Text("Ура!")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .foregroundStyle(.white)
                        .background(Color.accentCoral, in: RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("evolutionDone")
            }
            .padding(24)
        }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityIdentifier("evolution")
        .task {
            try? await Task.sleep(for: .milliseconds(500))
            trigger = PetTrigger(.evolve(to: moment.to))
        }
    }

    private var message: some View {
        VStack(spacing: 16) {
            PetView(stage: moment.from, mood: .happy, trigger: trigger)
                .frame(width: 240, height: 240)
            Text(title)
                .font(.title.bold())
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text("Со следующего дня норма — \(moment.nextGoal) ладони")
                .font(.headline)
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.ink)
                .fixedSize(horizontal: false, vertical: true)
            if moment.newGoals.contains(.water) {
                HStack(spacing: 8) {
                    Image("icon-glass-full")
                        .resizable()
                        .frame(width: 28, height: 28)
                        .accessibilityHidden(true)
                    Text("Новая цель — вода: \(WaterWords.perDay(waterGoal))")
                        .font(.headline)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Color.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var title: LocalizedStringKey {
        moment.to == .adult ? "\(name) стал взрослым!" : "\(name) стал подростком!"
    }
}

/// Slowly turning warm rays behind the beaver.
private struct RaysView: View {
    @State private var turn = false

    var body: some View {
        GeometryReader { geo in
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height * 0.36)
            let radius = max(geo.size.width, geo.size.height)
            Path { path in
                for i in 0..<12 {
                    let start = Angle.degrees(Double(i) * 30 - 6), end = Angle.degrees(Double(i) * 30 + 6)
                    path.move(to: center)
                    path.addArc(center: center, radius: radius, startAngle: start, endAngle: end, clockwise: false)
                    path.closeSubpath()
                }
            }
            .fill(Color(red: 1.0, green: 0.95, blue: 0.75).opacity(0.55))
            .rotationEffect(.degrees(turn ? 30 : 0), anchor: UnitPoint(x: 0.5, y: 0.36))
            .onAppear {
                withAnimation(.linear(duration: 12).repeatForever(autoreverses: false)) { turn = true }
            }
        }
    }
}

/// Confetti in the app's style: the placeholder confetti pieces falling once.
private struct ConfettiView: View {
    private struct Piece: Identifiable {
        let id: Int
        let image: String
        let x: CGFloat
        let size: CGFloat
        let spin: Double
        let delay: Double
        let duration: Double
    }

    @State private var pieces: [Piece] = []
    @State private var fallen = false

    var body: some View {
        GeometryReader { geo in
            ForEach(pieces) { piece in
                Image(piece.image)
                    .resizable()
                    .frame(width: piece.size, height: piece.size)
                    .rotationEffect(.degrees(fallen ? piece.spin : 0))
                    .position(x: piece.x * geo.size.width, y: fallen ? geo.size.height + 40 : -40)
                    .animation(.easeIn(duration: piece.duration).delay(piece.delay), value: fallen)
            }
        }
        .onAppear {
            let names = ["confetti-strip", "confetti-dot", "confetti-triangle", "confetti-chip", "confetti-sparkle"]
            pieces = (0..<28).map { i in
                Piece(id: i, image: names[i % names.count], x: .random(in: 0.05...0.95), size: .random(in: 16...26),
                      spin: .random(in: -360...360), delay: .random(in: 0...0.8), duration: .random(in: 1.8...3.0))
            }
            fallen = true
        }
    }
}
