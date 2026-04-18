import Foundation

nonisolated enum SnapshotProvenance: String, Codable, Sendable {
    case embeddedPayload
    case ssrFallback
}
