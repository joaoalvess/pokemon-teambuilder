import Foundation

nonisolated struct CachePolicy: Sendable {
    let ttl: TimeInterval

    static let pokedexIndex = CachePolicy(ttl: 60 * 60 * 24)
    static let pokemonDetail = CachePolicy(ttl: 60 * 60 * 24)
    static let topTeams = CachePolicy(ttl: 60 * 60 * 6)
    static let sprite = CachePolicy(ttl: 60 * 60 * 24 * 30)

    func expirationDate(from fetchedAt: Date) -> Date {
        fetchedAt.addingTimeInterval(ttl)
    }
}
