import MusclePetCore

/// What VoiceOver says about the beaver: name, stage and mood.
/// A sad beaver "misses you" (скучает): no guilt, in the spirit of the design.
enum PetDescription {
    static func accessibilityLabel(name: String, stage: Stage, mood: Mood) -> String {
        "\(name), \(stageWord(stage)), \(moodWord(mood))"
    }

    private static func stageWord(_ stage: Stage) -> String {
        switch stage {
        case .baby: String(localized: "малыш")
        case .teen: String(localized: "подросток")
        case .adult: String(localized: "взрослый")
        }
    }

    private static func moodWord(_ mood: Mood) -> String {
        switch mood {
        case .normal: String(localized: "ждёт")
        case .happy: String(localized: "радуется")
        case .sleepy: String(localized: "сонный")
        case .sad: String(localized: "скучает")
        }
    }
}
