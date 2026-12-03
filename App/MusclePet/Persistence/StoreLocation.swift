import Foundation

/// Where the SwiftData store lives. In the App Group container when the app has it, so the
/// widget's data comes from the same place; otherwise in the app's own Application Support.
enum StoreLocation {
    private static let sidecars = ["-wal", "-shm"]

    static func storeURL(groupContainer: URL?, appSupport: URL) -> URL {
        guard let groupContainer else { return appSupport.appending(path: "default.store") }
        return groupContainer.appending(path: "Library/Application Support/MusclePet.store")
    }

    /// The store of this build.
    static var current: URL {
        storeURL(groupContainer: AppGroup.containerURL, appSupport: .applicationSupportDirectory)
    }

    /// Moves the store plans 2–3 left in Application Support to `storeURL`, once: only when
    /// there is no store at `storeURL` yet. The sidecars go first and the main file last,
    /// so an interrupted move is simply repeated on the next launch.
    @discardableResult
    static func moveLegacyStore(from appSupport: URL, to storeURL: URL, fileManager: FileManager = .default) throws -> Bool {
        let legacy = appSupport.appending(path: "default.store")
        guard legacy.standardizedFileURL != storeURL.standardizedFileURL,
              fileManager.fileExists(atPath: path(legacy)),
              !fileManager.fileExists(atPath: path(storeURL)) else { return false }
        try fileManager.createDirectory(at: storeURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        for suffix in sidecars {
            let from = URL(filePath: path(legacy) + suffix), to = URL(filePath: path(storeURL) + suffix)
            guard fileManager.fileExists(atPath: path(from)) else { continue }
            if fileManager.fileExists(atPath: path(to)) { try fileManager.removeItem(at: to) }
            try fileManager.moveItem(at: from, to: to)
        }
        try fileManager.moveItem(at: legacy, to: storeURL)
        return true
    }

    /// Every store file of this build and of plans 2–3 (`-resetData`).
    static func allStoreFiles() -> [URL] {
        let legacy = URL.applicationSupportDirectory.appending(path: "default.store")
        return [current, legacy].flatMap { url in ([""] + sidecars).map { URL(filePath: path(url) + $0) } }
    }

    private static func path(_ url: URL) -> String { url.path(percentEncoded: false) }
}
