import Foundation

nonisolated struct PokemonStat: Identifiable, Codable, Sendable, Equatable {
    let label: String
    let value: Int

    var id: String { label }
}
