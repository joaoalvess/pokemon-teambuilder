import Foundation

nonisolated struct TopTeamPreview: Identifiable, Codable, Sendable, Equatable {
    let ranking: Int
    let author: String
    let authorId: String
    let record: String
    let wins: Int
    let losses: Int
    let ties: Int
    let tournamentId: String
    let tournamentLabel: String
    let fullIndex: Int
    let sourceURL: URL
    let spotlightClass: String
    let archetypes: [String]
    let pokemon: [TopTeamPreviewPokemon]

    var id: String {
        "\(tournamentId)|\(authorId)|\(fullIndex)"
    }
}
