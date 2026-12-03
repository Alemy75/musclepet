import MusclePetCore
import Testing
@testable import MusclePet

struct PetDescriptionTests {
    @Test func labelsForAllStagesAndMoods() {
        #expect(PetDescription.accessibilityLabel(name: "Бобби", stage: .teen, mood: .happy) == "Бобби, подросток, радуется")
        #expect(PetDescription.accessibilityLabel(name: "Бобби", stage: .baby, mood: .sad) == "Бобби, малыш, скучает")
        #expect(PetDescription.accessibilityLabel(name: "Бобби", stage: .adult, mood: .sleepy) == "Бобби, взрослый, сонный")
        #expect(PetDescription.accessibilityLabel(name: "Бобби", stage: .baby, mood: .normal) == "Бобби, малыш, ждёт")
        var labels = Set<String>()
        for stage in Stage.allCases {
            for mood in [Mood.normal, .happy, .sleepy, .sad] {
                labels.insert(PetDescription.accessibilityLabel(name: "Бобби", stage: stage, mood: mood))
            }
        }
        #expect(labels.count == 12)
        #expect(!labels.contains { $0.contains("грустн") })      // never "sad": the beaver misses you
    }
}
