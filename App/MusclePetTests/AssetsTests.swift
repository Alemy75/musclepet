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

    @Test func appIconInBundle() throws {
        let icons = try #require(Bundle.main.object(forInfoDictionaryKey: "CFBundleIcons") as? [String: Any])
        let primary = try #require(icons["CFBundlePrimaryIcon"] as? [String: Any])
        #expect(primary["CFBundleIconName"] as? String == "AppIcon")
    }

    @Test func versionsFromProject() {
        #expect(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String == "0.1.0")
        #expect(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String == "1")
    }

    @Test func noEncryptionDeclared() {
        #expect(Bundle.main.object(forInfoDictionaryKey: "ITSAppUsesNonExemptEncryption") as? Bool == false)
    }

    @Test func beaverNamesFollowTheArtFiles() {
        #expect(ArtName.beaver(.teen, .sleepy) == "beaver-teen-sleepy")
    }
}
