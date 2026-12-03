import MusclePetCore

/// The only events the app sends (design §12.1). Parameters are limited to `day`, `stage`,
/// `answer` and `kind`: never the beaver's name, palm counts or times.
enum AnalyticsEvent: Equatable {
    case onboardingCompleted
    case appOpen
    case palmLogged(yesterday: Bool)
    case palmUndone
    /// The day's goal was reached; once per app day.
    case strengthDay
    /// The user saw the evolution to this stage.
    case stageReached(Stage)
    case ceilingAnswer(CeilingAnswer)
    case reminderOpened(ReminderKind)
    /// A glass of water (plan 7). Like palms, the count is never sent.
    case waterLogged(yesterday: Bool)
    case waterUndone

    var name: String {
        switch self {
        case .onboardingCompleted: "onboarding_completed"
        case .appOpen: "app_open"
        case .palmLogged: "palm_logged"
        case .palmUndone: "palm_undone"
        case .strengthDay: "strength_day"
        case .stageReached: "stage_reached"
        case .ceilingAnswer: "ceiling_answer"
        case .reminderOpened: "reminder_opened"
        case .waterLogged: "water_logged"
        case .waterUndone: "water_undone"
        }
    }

    var parameters: [String: String] {
        switch self {
        case .palmLogged(let yesterday), .waterLogged(let yesterday):
            ["day": yesterday ? "yesterday" : "today"]
        case .stageReached(let stage):
            ["stage": Self.value(stage)]
        case .ceilingAnswer(let answer):
            ["answer": Self.value(answer)]
        case .reminderOpened(let kind):
            ["kind": Self.value(kind)]
        case .onboardingCompleted, .appOpen, .palmUndone, .strengthDay, .waterUndone:
            [:]
        }
    }

    private static func value(_ stage: Stage) -> String {
        switch stage {
        case .baby: "baby"
        case .teen: "teen"
        case .adult: "adult"
        }
    }

    private static func value(_ answer: CeilingAnswer) -> String {
        switch answer {
        case .justRight: "just_right"
        case .more: "more"
        case .harder: "too_hard"                          // «Тяжело»: the goal goes down
        }
    }

    private static func value(_ kind: ReminderKind) -> String {
        switch kind {
        case .midday: "midday"
        case .evening: "evening"
        case .missYou: "miss_you"
        }
    }
}
