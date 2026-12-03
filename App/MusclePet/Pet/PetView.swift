import MusclePetCore
import SwiftUI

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
