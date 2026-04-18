import Foundation

nonisolated struct FeaturedTeamSummary: Identifiable, Codable, Sendable, Equatable {
    let teamNumber: Int
    let author: String
    let record: String
    let eventId: String
    let pokemon: [String]
    let featuredSetPokemon: String
    let ability: String?
    let item: String?
    let moves: [String]

    var id: Int { teamNumber }
}
