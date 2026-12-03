import Foundation
import MusclePetCore
import TelemetryDeck
import Testing
@testable import MusclePet

/// Anonymous analytics (design §12.1): eight events, no name, nothing about food.
@MainActor
struct AnalyticsTests {
    private let everyEvent: [AnalyticsEvent] = [
        .onboardingCompleted, .appOpen, .palmLogged(yesterday: false), .palmLogged(yesterday: true), .palmUndone,
        .strengthDay, .stageReached(.teen), .stageReached(.adult), .ceilingAnswer(.justRight), .ceilingAnswer(.more),
        .ceilingAnswer(.harder), .reminderOpened(.midday), .reminderOpened(.evening), .reminderOpened(.missYou),
        .waterLogged(yesterday: false), .waterLogged(yesterday: true), .waterUndone,
    ]

    private func home(_ time: String = "2026-12-03 12:00") -> (HomeModel, RecordingSink, ProgressStore) {
        let store = berlinStore(TestClock(at(time)))
        let sink = RecordingSink()
        let model = HomeModel(store: store, analytics: sink, defaults: freshDefaults())
        model.onAppear()
        return (model, sink, store)
    }

    @Test func eventNamesMatchDesign() {
        #expect(Set(everyEvent.map(\.name)) == ["onboarding_completed", "app_open", "palm_logged", "palm_undone",
                                                "strength_day", "stage_reached", "ceiling_answer", "reminder_opened",
                                                "water_logged", "water_undone"])
        #expect(AnalyticsEvent.waterLogged(yesterday: true).parameters == ["day": "yesterday"])
        #expect(AnalyticsEvent.waterUndone.parameters.isEmpty)
        #expect(AnalyticsEvent.palmLogged(yesterday: true).parameters == ["day": "yesterday"])
        #expect(AnalyticsEvent.stageReached(.adult).parameters == ["stage": "adult"])
        #expect(AnalyticsEvent.ceilingAnswer(.justRight).parameters == ["answer": "just_right"])
        #expect(AnalyticsEvent.ceilingAnswer(.more).parameters == ["answer": "more"])
        // «Тяжело» lowers the goal: "harder" would read as "wants it harder" on a dashboard
        #expect(AnalyticsEvent.ceilingAnswer(.harder).parameters == ["answer": "too_hard"])
        #expect(AnalyticsEvent.reminderOpened(.missYou).parameters == ["kind": "miss_you"])
    }

    @Test func telemetryDeckSendsOnlyOurEvents() {              // final review #2: no SDK signals of its own
        let config = TelemetryDeckSink.makeConfig(appID: "TEST-APP-ID")
        #expect(!config.sendNewSessionBeganSignal)               // "TelemetryDeck.Session.started"
        #expect(!config.sessionStatsEnabled)                     // "TelemetryDeck.Acquisition.newInstallDetected"
    }

    @Test func noEventCarriesPersonalData() {
        let allowed: Set<String> = ["day", "stage", "answer", "kind"]
        #expect(everyEvent.allSatisfy { Set($0.parameters.keys).isSubset(of: allowed) })
        let (model, sink, store) = home()
        store.setName("Пончик")
        model.addPalm()
        model.addPalm()
        model.undo()
        #expect(!sink.events.isEmpty)
        #expect(sink.events.allSatisfy { event in !event.parameters.values.contains { $0.contains("Пончик") } })
    }

    @Test func logToGoalSendsPalmsAndStrengthDay() {
        let (model, sink, _) = home()
        model.addPalm()
        model.addPalm()
        #expect(sink.events == [.palmLogged(yesterday: false), .palmLogged(yesterday: false), .strengthDay])
    }

    @Test func strengthDayOncePerDay() {
        let (model, sink, _) = home()
        model.addPalm()
        model.addPalm()
        model.undo()
        model.addPalm()
        #expect(sink.events.filter { $0 == .strengthDay }.count == 1)
    }

    @Test func yesterdayLogTagged() {
        let (model, sink, _) = home()
        model.select(.yesterday)
        model.addPalm()
        #expect(sink.events == [.palmLogged(yesterday: true)])
    }

    @Test func undoSends() {
        let (model, sink, _) = home()
        model.addPalm()
        model.undo()
        #expect(sink.events.last == .palmUndone)
    }

    @Test func evolutionSendsStageReached() {
        let store = berlinStore(TestClock(at("2026-12-03 12:00")))
        store.seedStrengthDays(6)
        let sink = RecordingSink()
        let model = HomeModel(store: store, analytics: sink, defaults: freshDefaults())
        model.onAppear()
        model.addPalm()
        model.addPalm()
        #expect(!sink.events.contains(.stageReached(.teen)))       // only once the user has seen it
        model.finishEvolution()
        #expect(sink.events.contains(.stageReached(.teen)))
    }

    @Test func ceilingAnswerSent() {
        let store = berlinStore(TestClock(at("2026-12-03 12:00")))
        store.seedStrengthDays(33)
        let sink = RecordingSink()
        let model = HomeModel(store: store, analytics: sink, defaults: freshDefaults())
        model.onAppear()
        model.finishEvolution()
        model.answerCeiling(.harder)
        #expect(sink.events.contains(.ceilingAnswer(.harder)))
    }

    @Test func waterEventsSent() {
        let store = berlinStore(TestClock(at("2026-12-03 12:00")))
        store.markShown(.evolved(to: .teen))
        let sink = RecordingSink()
        let model = HomeModel(store: store, analytics: sink, defaults: freshDefaults())
        model.onAppear()
        model.addGlass()
        model.select(.yesterday)
        model.addGlass()
        model.undo()
        #expect(sink.events.suffix(3) == [.waterLogged(yesterday: false), .waterLogged(yesterday: true), .waterUndone])
    }

    @Test func onboardingCompletedSent() {
        let sink = RecordingSink()
        let model = OnboardingModel(store: berlinStore(TestClock(at("2026-12-03 12:00"))), analytics: sink)
        model.finish()
        #expect(sink.events == [.onboardingCompleted])
    }
}
