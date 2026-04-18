import Foundation

nonisolated struct PokemonDetail: Codable, Sendable, Equatable {
    let slug: PokemonSlug
    let pokemonName: String
    let formatCode: String
    let formatLabel: String
    let game: String
    let dataDate: String
    let webPageURL: URL
    let aiDataURL: URL
    let commonMoves: [PokemonPercentEntry]
    let commonAbilities: [PokemonPercentEntry]
    let commonItems: [PokemonPercentEntry]
    let commonTeammates: [PokemonPercentEntry]
    let featuredTeams: [FeaturedTeamSummary]
    let baseStats: [PokemonStat]
}
