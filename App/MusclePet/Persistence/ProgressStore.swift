import Foundation
import MusclePetCore
import OSLog
import SwiftData

/// Bridges SwiftData storage and the pure rules of `MusclePetCore`.
/// Everything the core needs is read from storage on demand; all writes go through here.
@MainActor
final class ProgressStore {
    let context: ModelContext
    let engine: ProgressEngine
    let clock: DayClock
    private let now: () -> Date
    /// Keeps an in-memory container alive for previews and tests.
    private let ownedContainer: ModelContainer?
    /// True when the real store could not be opened and the app runs on a temporary one:
    /// nothing logged now survives a relaunch, and the screen must say so.
    let isFallback: Bool

    convenience init(context: ModelContext, engine: ProgressEngine = ProgressEngine(), clock: DayClock,
                     now: @escaping () -> Date = Date.init, isFallback: Bool = false) {
        self.init(context: context, engine: engine, clock: clock, now: now, ownedContainer: nil, isFallback: isFallback)
    }

    private init(context: ModelContext, engine: ProgressEngine, clock: DayClock,
                 now: @escaping () -> Date, ownedContainer: ModelContainer?, isFallback: Bool) {
        self.context = context
        self.engine = engine
        self.clock = clock
        self.now = now
        self.ownedContainer = ownedContainer
        self.isFallback = isFallback
    }

    static func makeContainer(inMemory: Bool) throws -> ModelContainer {
        if !inMemory {
            // The default store lives in Application Support, which does not exist on first launch.
            try FileManager.default.createDirectory(at: .applicationSupportDirectory, withIntermediateDirectories: true)
        }
        let schema = Schema([PalmEntry.self, DayRecord.self, PetProfileRecord.self])
        return try ModelContainer(for: schema, configurations: ModelConfiguration(isStoredInMemoryOnly: inMemory))
    }

    /// The clock the app uses in production. `autoupdatingCurrent` follows time-zone changes
    /// while the app stays suspended (a trip abroad), unlike a captured `.current`.
    static func systemClock() -> DayClock {
        DayClock(calendar: .autoupdatingCurrent)
    }

    /// Deletes the on-disk store (UI tests start from a clean state with `-resetData`).
    static func deletePersistentStore() {
        for suffix in ["", "-shm", "-wal"] {
            try? FileManager.default.removeItem(at: URL.applicationSupportDirectory.appending(path: "default.store\(suffix)"))
        }
    }

    static func inMemory(clock: DayClock, now: @escaping () -> Date, isFallback: Bool = false) -> ProgressStore {
        let container = try! makeContainer(inMemory: true)
        return ProgressStore(context: container.mainContext, engine: ProgressEngine(), clock: clock,
                             now: now, ownedContainer: container, isFallback: isFallback)
    }

    var today: DayKey { clock.dayKey(for: now()) }

    // MARK: Reading

    func days() -> [DayKey: DayLog] {
        let entries = fetch(FetchDescriptor<PalmEntry>())
        var palms: [Int: Int] = [:]
        for entry in entries { palms[entry.dayNumber, default: 0] += 1 }
        var result: [DayKey: DayLog] = [:]
        for record in fetch(FetchDescriptor<DayRecord>()) {
            guard let day = DayKey(number: record.dayNumber) else { continue }
            result[day] = DayLog(palms: palms[record.dayNumber] ?? 0, goal: record.goal)
        }
        // Palms without a day record should not exist; if they do, give them the goal history implies.
        let profile = profile()
        for (number, count) in palms.sorted(by: { $0.key < $1.key }) {
            guard let day = DayKey(number: number), result[day] == nil else { continue }
            result[day] = DayLog(palms: count, goal: engine.goalForDay(day, today: today, days: result, profile: profile))
        }
        return result
    }

    func profile() -> ProfileState {
        let record = profileRecord()
        return ProfileState(
            createdDay: DayKey(number: record.createdDayNumber) ?? today,
            highestStage: Stage(rawValue: record.highestStage) ?? .baby,
            shownEvents: Set(record.shownEvents.compactMap(ShownEvent.init(rawValue:))),
            goalOverride: record.goalOverride
        )
    }

    var name: String { profileRecord().name }

    func snapshot() -> ProgressSnapshot {
        engine.snapshot(today: today, days: days(), profile: profile())
    }

    // MARK: Writing

    /// A beaver name is 1–20 characters once surrounding spaces are trimmed.
    static func isValidName(_ name: String) -> Bool {
        (1...20).contains(name.trimmingCharacters(in: .whitespacesAndNewlines).count)
    }

    /// Saves the beaver's name: trimmed, 1–20 characters. Anything else keeps the old name.
    @discardableResult
    func setName(_ name: String) -> Bool {
        guard Self.isValidName(name) else { return false }
        profileRecord().name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        save()
        return true
    }

    var onboardingDone: Bool { profileRecord().onboardingDone }

    func completeOnboarding() {
        profileRecord().onboardingDone = true
        save()
    }

    func answerCeiling(_ answer: CeilingAnswer) {
        write(engine.applyCeilingAnswer(answer, profile: profile()))
    }

    /// Manual goal from settings: adults only, clamped to 2…6 by the core.
    @discardableResult
    func setManualGoal(_ goal: Int) -> Bool {
        guard let updated = engine.setManualGoal(goal, days: days(), profile: profile()) else { return false }
        write(updated)
        return true
    }

    /// Debug only: `count` strength days in a row, ending the day before yesterday,
    /// each with the goal its history implies. The profile's creation day moves back to the first one.
    func seedStrengthDays(_ count: Int) {
        guard count > 0 else { return }
        let first = today.adding(days: -(count + 1))
        let record = profileRecord()
        if record.createdDayNumber > first.number { record.createdDayNumber = first.number }
        for offset in stride(from: count + 1, through: 2, by: -1) {
            let day = today.adding(days: -offset)
            ensureDayRecord(for: day)
            let goal = days()[day]?.goal ?? engine.config.babyGoal
            for _ in 0..<goal { context.insert(PalmEntry(createdAt: now(), dayNumber: day.number)) }
        }
        save()
    }

    /// Fixes the goal of `day` the first time the day is touched.
    func ensureDayRecord(for day: DayKey) {
        let number = day.number
        let existing = fetch(FetchDescriptor<DayRecord>(predicate: #Predicate { $0.dayNumber == number }))
        guard existing.isEmpty else { return }
        let goal = engine.goalForDay(day, today: today, days: days(), profile: profile())
        context.insert(DayRecord(dayNumber: number, goal: goal))
        save()
    }

    @discardableResult
    func logPalm(on day: DayKey) -> Bool {
        guard engine.canLog(on: day, today: today, days: days()) else { return false }
        ensureDayRecord(for: day)
        context.insert(PalmEntry(createdAt: now(), dayNumber: day.number))
        save()
        return true
    }

    /// Removes the most recent palm of `day`.
    @discardableResult
    func undoPalm(on day: DayKey) -> Bool {
        guard engine.canUndo(on: day, today: today, days: days()) else { return false }
        let number = day.number
        var descriptor = FetchDescriptor<PalmEntry>(predicate: #Predicate { $0.dayNumber == number },
                                                    sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        descriptor.fetchLimit = 1
        guard let latest = fetch(descriptor).first else { return false }
        context.delete(latest)
        save()
        return true
    }

    func markShown(_ event: PetEvent) {
        write(engine.markShown(event, profile: profile()))
    }

    // MARK: Private

    /// The one profile. If several exist, the oldest wins, so the choice never flips.
    /// A failed read never creates a second profile: a temporary, unsaved one is used instead.
    private func profileRecord() -> PetProfileRecord {
        let oldestFirst = FetchDescriptor<PetProfileRecord>(sortBy: [SortDescriptor(\.createdDayNumber)])
        let existing: [PetProfileRecord]
        do {
            existing = try context.fetch(oldestFirst)
        } catch {
            report("profile fetch failed", error)
            return PetProfileRecord(name: String(localized: "Бобби"), createdDayNumber: today.number)
        }
        if let oldest = existing.first { return oldest }
        let record = PetProfileRecord(name: String(localized: "Бобби"), createdDayNumber: today.number)
        context.insert(record)
        save()
        return record
    }

    private func write(_ profile: ProfileState) {
        let record = profileRecord()
        record.highestStage = profile.highestStage.rawValue
        record.shownEvents = profile.shownEvents.map(\.rawValue).sorted()
        record.goalOverride = profile.goalOverride
        save()
    }

    private func fetch<T>(_ descriptor: FetchDescriptor<T>) -> [T] {
        do {
            return try context.fetch(descriptor)
        } catch {
            report("fetch \(T.self) failed", error)
            return []
        }
    }

    private func save() {
        do {
            try context.save()
        } catch {
            report("save failed", error)
        }
    }

    /// Storage errors are never silent: they go to the system log, and stop debug builds.
    private func report(_ what: String, _ error: Error) {
        Self.log.error("\(what, privacy: .public): \(String(describing: error), privacy: .public)")
        assertionFailure("\(what): \(error)")
    }

    static let log = Logger(subsystem: "app.musclepet.MusclePet", category: "storage")
}
