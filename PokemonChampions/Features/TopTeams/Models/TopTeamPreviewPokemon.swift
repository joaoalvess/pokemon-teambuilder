import Foundation

nonisolated struct TopTeamPreviewPokemon: Identifiable, Codable, Sendable, Equatable {
    let name: String
    let item: String?
    let spriteKey: SpriteKey?

    var id: String {
        "\(name)|\(spriteKey?.rawValue ?? "none")|\(item ?? "none")"
    }
}
