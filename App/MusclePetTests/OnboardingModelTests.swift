import Foundation
import MusclePetCore
import SwiftData
import Testing
@testable import MusclePet

@MainActor
struct OnboardingModelTests {
    private func setup() -> (OnboardingModel, ProgressStore) {
        let store = berlinStore(TestClock(at("2026-12-03 12:00")))
        return (OnboardingModel(store: store), store)
    }

    @Test func walksAllSteps() {
        let (model, _) = setup()
        #expect(model.step == .welcome)
        model.next()
        #expect(model.step == .name)
        model.next()
        #expect(model.step == .palm)
        model.next()
        #expect(model.step == .start)
    }

    @Test func nameStepBlocksEmptyName() {
        let (model, _) = setup()
        model.next()
        model.name = "   "
        #expect(!model.canContinue)
        model.next()
        #expect(model.step == .name)
    }

    @Test func nameSavedOnNext() {
        let (model, store) = setup()
        model.next()
        model.name = "Пончик"
        model.next()
        #expect(store.name == "Пончик")
    }

    @Test func nameKeptWhenKilledOnNameStep() {                // final review #4
        let (first, store) = setup()
        first.next()
        first.name = "Пончик"                                      // typed, then the app was killed before "Дальше"
        #expect(store.name == "Пончик")
        #expect(OnboardingModel(store: store).name == "Пончик")
        first.name = "  "
        #expect(store.name == "Пончик")                           // a cleared field never wipes the name
    }

    @Test func finishMarksDone() {
        let (model, store) = setup()
        model.finish()
        #expect(store.onboardingDone)
    }

    @Test func interruptedOnboardingResumes() throws {             // Review Focus 4
        let (first, store) = setup()
        first.next()
        first.name = "Пончик"
        first.next()                                               // name saved, then the app was killed
        let again = OnboardingModel(store: store)
        #expect(again.step == .welcome)
        #expect(again.name == "Пончик")
        #expect(!store.onboardingDone)
        #expect(try store.context.fetchCount(FetchDescriptor<PetProfileRecord>()) == 1)
    }
}
