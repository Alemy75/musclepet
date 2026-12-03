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
