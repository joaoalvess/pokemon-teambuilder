import Foundation

nonisolated struct PokemonPercentEntry: Identifiable, Codable, Sendable, Equatable {
    let name: String
    let percent: Double

    var id: String { name }
}
