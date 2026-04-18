import Foundation

nonisolated struct TopTeamsSnapshot: Codable, Sendable, Equatable {
    let formatCode: String
    let formatLabel: String
    let sourceURL: URL
    let teams: [TopTeamPreview]
}
