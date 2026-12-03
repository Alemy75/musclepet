import Foundation
import MusclePetCore
import Testing
@testable import MusclePet

@MainActor
struct SettingsModelTests {
    private func adultStore() -> ProgressStore {
        let store = berlinStore(TestClock(at("2026-12-03 12:00")))
        store.seedStrengthDays(30)
        store.markShown(.evolved(to: .teen))
        store.markShown(.evolved(to: .adult))
        return store
    }

    @Test func goalLockedBeforeAdult() {
        let store = berlinStore(TestClock(at("2026-12-03 12:00")))
        let model = SettingsModel(store: store, defaults: freshDefaults())
        #expect(!model.canEditGoal)
        model.changeGoal(by: 1)
        #expect(store.profile().goalOverride == nil)
    }

    @Test func goalStepsWithinRange() {
        let store = adultStore()
        let model = SettingsModel(store: store, defaults: freshDefaults())
        #expect(model.canEditGoal)
        #expect(model.goal == 4)
        model.changeGoal(by: 1)
        model.changeGoal(by: 1)
        model.changeGoal(by: 1)
        #expect(model.goal == 6)
        for _ in 0..<6 { model.changeGoal(by: -1) }
        #expect(model.goal == 2)
        #expect(store.profile().goalOverride == 2)
    }

    @Test func emptyNameKeepsOld() {
        let store = berlinStore(TestClock(at("2026-12-03 12:00")))
        let model = SettingsModel(store: store, defaults: freshDefaults())
        model.name = "   "
        model.saveName()
        #expect(store.name == "Бобби")
        #expect(model.name == "Бобби")
        model.name = " Пончик "
        model.saveName()
        #expect(store.name == "Пончик")
    }

    @Test func validNameSavedAsTyped() {                       // final review #10: swipe-dismiss order
        let store = berlinStore(TestClock(at("2026-12-03 12:00")))
        let model = SettingsModel(store: store, defaults: freshDefaults())
        model.name = "Пончик"
        #expect(store.name == "Пончик")                           // no saveName: the sheet may close first
        model.name = ""
        #expect(store.name == "Пончик")                           // an empty field never wipes the name
    }

    @Test func reminderSettingsPersist() {
        let store = berlinStore(TestClock(at("2026-12-03 12:00")))
        let defaults = freshDefaults()
        let model = SettingsModel(store: store, defaults: defaults)
        #expect(model.remindersEnabled)
        #expect(model.midday == ReminderTime(hour: 13, minute: 0))
        model.remindersEnabled = false
        model.midday = ReminderTime(hour: 14, minute: 30)
        model.evening = ReminderTime(hour: 20, minute: 15)
        let again = SettingsModel(store: store, defaults: defaults)
        #expect(!again.remindersEnabled)
        #expect(again.midday == ReminderTime(hour: 14, minute: 30))
        #expect(again.evening == ReminderTime(hour: 20, minute: 15))
    }

    @Test func turningRemindersOnAsksPermission() async {        // installs that finished onboarding earlier
        let store = berlinStore(TestClock(at("2026-12-03 09:00")))
        let center = FakeNotificationCenter(status: .notDetermined)
        let scheduler = ReminderScheduler(center: center, store: store, settings: { ReminderSettings() })
        let model = SettingsModel(store: store, defaults: freshDefaults(), reminders: scheduler)
        model.remindersEnabled = false
        await model.pendingUpdate?.value
        #expect(!center.permissionAsked)
        model.remindersEnabled = true
        await model.pendingUpdate?.value
        #expect(center.permissionAsked)
        #expect(!center.pending.isEmpty)
    }

    @Test func palmPluralsInCompiledCatalog() throws {          // design §12.2: plurals live in the catalog
        // the built app's catalog, not the source file: a simulator test cannot read ~/Documents
        let url = try #require(Bundle.main.url(forResource: "Localizable", withExtension: "stringsdict",
                                               subdirectory: nil, localization: "ru"))
        let table = try #require(NSDictionary(contentsOf: url) as? [String: Any])
        #expect(table["%lld ладонь"] != nil)
        #expect(table["%lld ладонь в день"] != nil)
    }

    @Test func goalLockedUntilAdultShown() {                    // plan 3 review: highestStage, not days
        let store = berlinStore(TestClock(at("2026-12-03 12:00")))
        store.seedStrengthDays(30)                                // adult by days, evolutions not seen yet
        #expect(!SettingsModel(store: store, defaults: freshDefaults()).canEditGoal)
        store.markShown(.evolved(to: .teen))
        store.markShown(.evolved(to: .adult))
        #expect(SettingsModel(store: store, defaults: freshDefaults()).canEditGoal)
    }

    @Test func goalChangeShowsHint() {
        let model = SettingsModel(store: adultStore(), defaults: freshDefaults())
        #expect(!model.goalChanged)
        model.changeGoal(by: 1)
        #expect(model.goalChanged)
    }

    @Test func longNameExplained() {
        let store = berlinStore(TestClock(at("2026-12-03 12:00")))
        let model = SettingsModel(store: store, defaults: freshDefaults())
        model.name = String(repeating: "б", count: 21)
        #expect(model.nameTooLong)
        #expect(store.name == "Бобби")
        model.name = String(repeating: "б", count: 20)
        #expect(!model.nameTooLong)
        let onboarding = OnboardingModel(store: store)
        onboarding.next()
        onboarding.name = String(repeating: "б", count: 21)
        #expect(onboarding.nameTooLong)
        #expect(!onboarding.canContinue)
    }

    @Test func waterGoalSettings() {                            // plan 7
        let defaults = freshDefaults()
        let store = ProgressStore.inMemory(clock: DayClock(calendar: calendar("Europe/Berlin")),
                                           now: { at("2026-12-03 12:00") }, waterDefaults: defaults)
        #expect(!SettingsModel(store: store, defaults: defaults).waterUnlocked)
        store.markShown(.evolved(to: .teen))
        let model = SettingsModel(store: store, defaults: defaults)
        #expect(model.waterUnlocked)
        #expect(model.waterGoal == 6)
        model.changeWaterGoal(by: 1)
        #expect(model.waterGoal == 7)
        #expect(WaterSettings.goal(defaults: defaults) == 7)
        for _ in 0..<5 { model.changeWaterGoal(by: 1) }
        #expect(model.waterGoal == 10)
        for _ in 0..<9 { model.changeWaterGoal(by: -1) }
        #expect(model.waterGoal == 4)
    }

    @Test func waterGoalChangeReachesTheWidget() {               // final review: the widget kept the old goal
        let defaults = freshDefaults()
        let store = ProgressStore.inMemory(clock: DayClock(calendar: calendar("Europe/Berlin")),
                                           now: { at("2026-12-03 12:00") }, waterDefaults: defaults)
        store.markShown(.evolved(to: .teen))
        var refreshed = 0
        store.didSave = { refreshed += 1 }
        let model = SettingsModel(store: store, defaults: defaults)
        model.changeWaterGoal(by: 2)
        #expect(refreshed > 0)                                    // the widget and reminders follow didSave
        let days = WidgetState.make(store: store).days
        #expect(days[0].waterGoal == 8)                           // no glass today yet: today's goal too
        #expect(days[1].waterGoal == 8)
    }

    @Test func waterGoalHintWhenTodayStarted() {                 // plan 7 Review Focus 3
        let defaults = freshDefaults()
        let store = ProgressStore.inMemory(clock: DayClock(calendar: calendar("Europe/Berlin")),
                                           now: { at("2026-12-03 12:00") }, waterDefaults: defaults)
        store.markShown(.evolved(to: .teen))
        let fresh = SettingsModel(store: store, defaults: defaults)
        fresh.changeWaterGoal(by: 1)
        #expect(!fresh.waterGoalChanged)                          // no glass today: the new goal is today's
        store.log(.water, on: store.today)
        let started = SettingsModel(store: store, defaults: defaults)
        started.changeWaterGoal(by: 1)
        #expect(started.waterGoalChanged)                         // today keeps its goal: "С завтрашнего дня"
    }

    @Test func hapticsDefaultOn() {
        let defaults = freshDefaults()
        let model = SettingsModel(store: berlinStore(TestClock(at("2026-12-03 12:00"))), defaults: defaults)
        #expect(model.hapticsEnabled)
        model.hapticsEnabled = false
        #expect(defaults.bool(forKey: SettingsModel.hapticsKey) == false)
        #expect(!SettingsModel(store: berlinStore(TestClock(at("2026-12-03 12:00"))), defaults: defaults).hapticsEnabled)
    }

    @Test func palmPlurals() {
        #expect(PalmWords.perDay(2) == "2 ладони в день")
        #expect(PalmWords.perDay(5) == "5 ладоней в день")
        #expect(PalmWords.perDay(1) == "1 ладонь в день")
        #expect(PalmWords.perDay(21) == "21 ладонь в день")
        #expect(PalmWords.perDay(11) == "11 ладоней в день")
        #expect(PalmWords.count(3) == "3 ладони")
        #expect(PalmWords.count(1) == "1 ладонь")
    }
}
