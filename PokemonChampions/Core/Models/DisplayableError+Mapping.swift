import Foundation

extension DisplayableError {
    enum Context: Sendable {
        case pokedexIndex
        case pokemonDetail(PokemonSlug)
        case topTeams
    }

    static func from(_ error: any Error, context: Context) -> DisplayableError {
        if let httpError = error as? HTTPError {
            switch httpError {
            case .transport:
                return DisplayableError(
                    title: "Falha de rede",
                    message: "Nao foi possivel falar com o Pikalytics agora.",
                    kind: .network
                )
            case .invalidStatusCode(404):
                switch context {
                case .pokemonDetail(let slug):
                    return DisplayableError(
                        title: "Pokemon nao encontrado",
                        message: "O Pikalytics nao retornou dados para \(slug.rawValue).",
                        kind: .contract
                    )
                case .pokedexIndex:
                    return DisplayableError(
                        title: "Indice indisponivel",
                        message: "O Pikalytics respondeu 404 para a lista principal.",
                        kind: .contract
                    )
                case .topTeams:
                    return DisplayableError(
                        title: "Top Teams indisponivel",
                        message: "O Pikalytics respondeu 404 para a pagina de Top Teams.",
                        kind: .contract
                    )
                }
            case .invalidStatusCode(let code):
                return DisplayableError(
                    title: "Resposta inesperada",
                    message: "O Pikalytics respondeu com status \(code).",
                    kind: .contract
                )
            case .unexpectedContentType(let expected, let actual, _, _):
                return DisplayableError(
                    title: "Contrato mudou",
                    message: "Content-Type inesperado. Esperado \(expected ?? "-"), recebido \(actual ?? "-").",
                    kind: .contract
                )
            case .unexpectedXContentType(let expected, let actual, _, _):
                return DisplayableError(
                    title: "Contrato mudou",
                    message: "X-Content-Type inesperado. Esperado \(expected ?? "-"), recebido \(actual ?? "-").",
                    kind: .contract
                )
            case .invalidResponse:
                return DisplayableError(
                    title: "Resposta invalida",
                    message: "Nao foi possivel interpretar a resposta HTTP.",
                    kind: .contract
                )
            case .cancelled:
                return DisplayableError(
                    title: "Cancelado",
                    message: "A operacao foi cancelada.",
                    kind: .unknown
                )
            }
        }

        if error is PikalyticsParseError {
            let message: String
            switch context {
            case .topTeams:
                message = "Nao foi possivel interpretar a pagina de Top Teams do Pikalytics."
            case .pokedexIndex, .pokemonDetail:
                message = "O formato retornado pelo Pikalytics nao bateu com o parser esperado."
            }
            return DisplayableError(
                title: "Falha ao interpretar dados",
                message: message,
                kind: .parse
            )
        }

        return DisplayableError(
            title: "Erro inesperado",
            message: "Nao foi possivel concluir a operacao.",
            kind: .unknown
        )
    }
}
