import Foundation
import Testing
@testable import MusclePet

/// Where the store lives and how a store from plans 2–3 moves into the App Group (Review Focus 2).
struct StoreLocationTests {
    private let files = FileManager.default

    private func tempDir() throws -> URL {
        let url = files.temporaryDirectory.appending(path: "store-\(UUID().uuidString)")
        try files.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private func exists(_ url: URL, _ suffix: String = "") -> Bool {
        files.fileExists(atPath: url.path(percentEncoded: false) + suffix)
    }

    @Test func storeInGroupWhenAvailable() {
        let url = StoreLocation.storeURL(groupContainer: URL(filePath: "/g"), appSupport: URL(filePath: "/s"))
        #expect(url.path(percentEncoded: false) == "/g/Library/Application Support/MusclePet.store")
    }

    @Test func storeInAppSupportWithoutGroup() {
        let url = StoreLocation.storeURL(groupContainer: nil, appSupport: URL(filePath: "/s"))
        #expect(url.path(percentEncoded: false) == "/s/default.store")
    }

    @Test func legacyStoreMovedOnce() throws {
        let support = try tempDir(), group = try tempDir()
        for suffix in ["", "-shm", "-wal"] {
            try Data("x\(suffix)".utf8).write(to: support.appending(path: "default.store\(suffix)"))
        }
        let target = StoreLocation.storeURL(groupContainer: group, appSupport: support)

        #expect(try StoreLocation.moveLegacyStore(from: support, to: target))
        for suffix in ["", "-shm", "-wal"] {
            #expect(exists(target, suffix))
            #expect(!exists(support.appending(path: "default.store\(suffix)")))
        }
        #expect(try Data(contentsOf: URL(filePath: target.path(percentEncoded: false) + "-wal")) == Data("x-wal".utf8))
        #expect(try !StoreLocation.moveLegacyStore(from: support, to: target))   // the second launch touches nothing
        #expect(exists(target))
    }

    @Test func groupStoreWinsOverLegacy() throws {
        let support = try tempDir(), group = try tempDir()
        try Data("old".utf8).write(to: support.appending(path: "default.store"))
        let target = StoreLocation.storeURL(groupContainer: group, appSupport: support)
        try files.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("new".utf8).write(to: target)

        #expect(try !StoreLocation.moveLegacyStore(from: support, to: target))
        #expect(try Data(contentsOf: target) == Data("new".utf8))
        #expect(exists(support.appending(path: "default.store")))           // left alone, never deleted
    }

    @Test func noMoveWithoutGroup() throws {
        let support = try tempDir()
        try Data("old".utf8).write(to: support.appending(path: "default.store"))
        let target = StoreLocation.storeURL(groupContainer: nil, appSupport: support)
        #expect(try !StoreLocation.moveLegacyStore(from: support, to: target))
        #expect(try Data(contentsOf: target) == Data("old".utf8))
    }

    @Test func standardSettingsAdoptedOnce() {
        let standard = UserDefaults(suiteName: "std-\(UUID().uuidString)")!
        let group = UserDefaults(suiteName: "grp-\(UUID().uuidString)")!
        standard.set(false, forKey: "hapticsEnabled")
        AppGroup.adoptStandardValues(from: standard, to: group, keys: ["hapticsEnabled"])
        #expect(group.object(forKey: "hapticsEnabled") as? Bool == false)
        group.set(true, forKey: "hapticsEnabled")
        AppGroup.adoptStandardValues(from: standard, to: group, keys: ["hapticsEnabled"])
        #expect(group.bool(forKey: "hapticsEnabled"))                        // a value in the group is never overwritten
    }
}
