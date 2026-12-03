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

    @Test func privacyManifestsDeclareUserDefaults() throws {   // final review #3: App Store Connect requires them
        let app = try #require(Bundle.main.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"))
        let plugIns = try #require(Bundle.main.builtInPlugInsURL)
        let widget = plugIns.appending(path: "MusclePetWidget.appex/PrivacyInfo.xcprivacy")
        for url in [app, widget] {
            let manifest = try #require(NSDictionary(contentsOf: url) as? [String: Any], "\(url.lastPathComponent) missing")
            #expect(manifest["NSPrivacyTracking"] as? Bool == false)
            let apis = try #require(manifest["NSPrivacyAccessedAPITypes"] as? [[String: Any]])
            let defaults = try #require(apis.first {
                $0["NSPrivacyAccessedAPIType"] as? String == "NSPrivacyAccessedAPICategoryUserDefaults"
            })
            #expect(Set(defaults["NSPrivacyAccessedAPITypeReasons"] as? [String] ?? []) == ["CA92.1", "1C8F.1"])
        }
    }

    @Test func waterArtInTheCatalog() {                         // plan 7: glasses and the barrel
        for name in ["icon-glass-full", "icon-glass-empty", "barrel", "barrel-water-mask"] {
            #expect(UIImage(named: name) != nil, "missing \(name)")
        }
    }

    @Test func beaverNamesFollowTheArtFiles() {
        #expect(ArtName.beaver(.teen, .sleepy) == "beaver-teen-sleepy")
    }
}
