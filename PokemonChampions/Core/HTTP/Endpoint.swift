import Foundation

nonisolated enum Endpoint: Sendable, Hashable {
    case pokedexIndex
    case pokemonDetail(PokemonSlug)
    case topTeamsHTML
    case sprite(SpriteKey)
}

extension Endpoint {
    private nonisolated static let siteBaseURL = URL(string: "https://www.pikalytics.com")!
    private nonisolated static let cdnBaseURL = URL(string: "https://cdn.pikalytics.com")!

    nonisolated var url: URL {
        switch self {
        case .pokedexIndex:
            return Self.siteBaseURL.appending(path: "ai/pokedex/\(PikalyticsFormat.slug)")
        case .pokemonDetail(let slug):
            return Self.siteBaseURL.appending(path: "ai/pokedex/\(PikalyticsFormat.slug)/\(slug.rawValue)")
        case .topTeamsHTML:
            return Self.siteBaseURL.appending(path: "topteams/\(PikalyticsFormat.slug)")
        case .sprite(let key):
            return Self.cdnBaseURL.appending(path: "images/championssprites/\(key.rawValue).png")
        }
    }

    nonisolated var expectedContentType: String? {
        switch self {
        case .pokedexIndex, .pokemonDetail: return "text/markdown"
        case .topTeamsHTML: return "text/html"
        case .sprite: return "image/png"
        }
    }

    nonisolated var expectedXContentType: String? {
        switch self {
        case .pokedexIndex: return "pokemon-format-index"
        case .pokemonDetail: return "pokemon-usage-statistics"
        case .topTeamsHTML, .sprite: return nil
        }
    }

    nonisolated var cacheKey: String {
        switch self {
        case .pokedexIndex: return "pokedex-index"
        case .pokemonDetail(let slug): return "pokemon-detail-\(slug.rawValue)"
        case .topTeamsHTML: return "top-teams"
        case .sprite(let key): return "sprite-\(key.rawValue)"
        }
    }

    nonisolated var logName: String {
        switch self {
        case .pokedexIndex: return "pokedexIndex"
        case .pokemonDetail(let slug): return "pokemonDetail(\(slug.rawValue))"
        case .topTeamsHTML: return "topTeamsHTML"
        case .sprite(let key): return "sprite(\(key.rawValue))"
        }
    }
}
