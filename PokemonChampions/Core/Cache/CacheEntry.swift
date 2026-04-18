import Foundation

nonisolated struct CacheEntry<Value: Codable & Sendable>: Codable, Sendable {
    let value: Value
    let fetchedAt: Date
    let expiresAt: Date
    let provenance: SnapshotProvenance
}
