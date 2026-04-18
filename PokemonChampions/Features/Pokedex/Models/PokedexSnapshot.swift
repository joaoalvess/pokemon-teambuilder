import Foundation

nonisolated struct PokedexSnapshot: Codable, Sendable, Equatable {
    let formatCode: String
    let formatLabel: String
    let game: String
    let dataDate: String
    let standardUIURL: URL
    let items: [PokedexEntry]
}
