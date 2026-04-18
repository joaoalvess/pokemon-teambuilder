import Foundation

nonisolated struct PokedexEntry: Identifiable, Codable, Sendable, Equatable {
    let rank: Int
    let pokemonName: String
    let usagePercent: Double
    let webPageURL: URL
    let aiDataURL: URL
    let slug: PokemonSlug

    var id: PokemonSlug { slug }
}
