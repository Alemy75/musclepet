import MusclePetCore
import SwiftUI

/// One-shot beaver animations (the Rive triggers of design §9.4).
enum PetAnimation: Equatable {
    case eat
    case welcomeBack
    case celebrate
    case evolve(to: Stage)
}

/// A request to play an animation. A new `id` replays even the same animation.
struct PetTrigger: Equatable {
    let id: UUID
    let animation: PetAnimation

    init(_ animation: PetAnimation) {
        self.id = UUID()
        self.animation = animation
    }
}

/// The placeholder beaver: the art for its stage and mood, always breathing, plus one-shot
/// animations. Same input as the future Rive view (design §9.4): stage, mood, trigger.
struct PetView: View {
    let stage: Stage
    let mood: Mood
    let trigger: PetTrigger?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The stage on screen. It only jumps ahead through the evolution animation.
    @State private var shownStage: Stage?
    @State private var breathing = false
    @State private var hop: CGFloat = 0
    @State private var squash: CGFloat = 1
    @State private var tilt: Double = 0
    @State private var grow: CGFloat = 1

    var body: some View {
        // Reduce Motion can change while the app runs: breathing follows it at once.
        let breathe = breathing && !reduceMotion
        Image(ArtName.beaver(shownStage ?? stage, mood))
            .resizable()
            .scaledToFit()
            .scaleEffect(x: (breathe ? 1.02 : 1) / squash, y: (breathe ? 0.98 : 1) * squash, anchor: .bottom)
            .scaleEffect(grow, anchor: .bottom)
            .rotationEffect(.degrees(tilt), anchor: .bottom)
            .offset(y: hop)
            .accessibilityLabel(Text("Бобёр"))
            .accessibilityIdentifier("beaver")
            .onAppear {
                if shownStage == nil { shownStage = stage }
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) { breathing = true }
            }
            .onChange(of: stage) { _, newStage in
                if case .evolve(let target) = trigger?.animation, target == newStage { return }
                shownStage = newStage
            }
            .onChange(of: trigger) { _, newTrigger in
                if let newTrigger { play(newTrigger.animation) }
            }
            .onChange(of: reduceMotion) { _, reduced in
                guard !reduced else { return }
                breathing = false
                withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) { breathing = true }
            }
    }

    private func play(_ animation: PetAnimation) {
        if case .evolve(let target) = animation, reduceMotion {
            shownStage = target
            return
        }
        guard !reduceMotion else { return }
        Task { @MainActor in
            // let the palm fly to the beaver first (home screen, ~0.45 s); evolution has its own timing
            if case .evolve = animation {} else {
                try? await Task.sleep(for: .milliseconds(380))
            }
            switch animation {
            case .eat:
                withAnimation(.easeOut(duration: 0.12)) { squash = 0.9 }
                try? await Task.sleep(for: .milliseconds(120))
                withAnimation(.spring(response: 0.25, dampingFraction: 0.5)) { squash = 1; hop = -8 }
                try? await Task.sleep(for: .milliseconds(180))
                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { hop = 0 }
            case .celebrate:
                withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) { hop = -36; tilt = -4 }
                try? await Task.sleep(for: .milliseconds(260))
                withAnimation(.spring(response: 0.35, dampingFraction: 0.55)) { hop = 0; tilt = 0 }
            case .welcomeBack:
                for angle in [-8.0, 8, -5, 0] {
                    withAnimation(.easeInOut(duration: 0.14)) { tilt = angle }
                    try? await Task.sleep(for: .milliseconds(140))
                }
            case .evolve(let target):
                withAnimation(.easeIn(duration: 0.35)) { grow = 1.18 }
                try? await Task.sleep(for: .milliseconds(350))
                shownStage = target
                withAnimation(.spring(response: 0.45, dampingFraction: 0.5)) { grow = 1 }
            }
        }
    }
}

/// Names of the placeholder art in the asset catalog (generated from Art/placeholder).
enum ArtName {
    static func beaver(_ stage: Stage, _ mood: Mood) -> String {
        "beaver-\(stageName(stage))-\(moodName(mood))"
    }

    private static func stageName(_ stage: Stage) -> String {
        switch stage {
        case .baby: "baby"
        case .teen: "teen"
        case .adult: "adult"
        }
    }

    private static func moodName(_ mood: Mood) -> String {
        switch mood {
        case .normal: "normal"
        case .happy: "happy"
        case .sleepy: "sleepy"
        case .sad: "sad"
        }
    }
}
