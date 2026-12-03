import SwiftData

/// Schema version 1: the models as they were in plans 2–3. Stores created then had no
/// version and open as this one, because the models are the same.
enum SchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)
    static var models: [any PersistentModel.Type] { [PalmEntry.self, DayRecord.self, PetProfileRecord.self] }
}

/// Schema version 2 (plan 7): the models of version 1 unchanged, plus entries and day goals
/// of the goals after protein (water first). Protein keeps its own tables, so nothing moves.
enum SchemaV2: VersionedSchema {
    static let versionIdentifier = Schema.Version(2, 0, 0)
    static var models: [any PersistentModel.Type] {
        [PalmEntry.self, DayRecord.self, PetProfileRecord.self, GoalEntry.self, GoalDayRecord.self]
    }
}

/// How older stores reach the current schema. New model fields with a default value still
/// migrate on their own; anything else gets a new schema version and a stage here.
enum MigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [SchemaV1.self, SchemaV2.self] }
    /// Version 2 only adds tables.
    static var stages: [MigrationStage] { [.lightweight(fromVersion: SchemaV1.self, toVersion: SchemaV2.self)] }
}

typealias PalmEntry = SchemaV1.PalmEntry
typealias DayRecord = SchemaV1.DayRecord
typealias PetProfileRecord = SchemaV1.PetProfileRecord
typealias GoalEntry = SchemaV2.GoalEntry
typealias GoalDayRecord = SchemaV2.GoalDayRecord
