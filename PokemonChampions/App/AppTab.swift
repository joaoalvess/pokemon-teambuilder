import Foundation

enum AppTab: Hashable, CaseIterable, Sendable {
    case pokedex
    case topTeams

    var title: String {
        switch self {
        case .pokedex: return "Pokedex"
        case .topTeams: return "Top Teams"
        }
    }

    var systemImage: String {
        switch self {
        case .pokedex: return "list.bullet.rectangle"
        case .topTeams: return "trophy"
        }
    }
}
