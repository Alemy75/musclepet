import MusclePetCore
import Testing
import UIKit
@testable import MusclePet

struct AssetsTests {
    @Test func everyBeaverStageAndMoodIsInTheCatalog() {
        for stage in Stage.allCases {
            for mood in [Mood.normal, .happy, .sleepy, .sad] {
                #expect(UIImage(named: ArtName.beaver(stage, mood)) != nil, "missing \(ArtName.beaver(stage, mood))")
            }
        }
    }

    @Test func sceneAndIconsAreInTheCatalog() {
        let names = ["lodge", "palm-guide"] +
            ["palm-full", "palm-empty", "strength-day", "calendar", "undo", "reminder", "check"].map { "icon-\($0)" }
        for name in names {
            #expect(UIImage(named: name) != nil, "missing \(name)")
        }
    }

    @Test func beaverNamesFollowTheArtFiles() {
        #expect(ArtName.beaver(.teen, .sleepy) == "beaver-teen-sleepy")
    }
}
