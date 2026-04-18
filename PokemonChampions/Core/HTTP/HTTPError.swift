import Foundation

nonisolated enum HTTPError: Error, Sendable, Equatable {
    case invalidStatusCode(Int)
    case unexpectedContentType(expected: String?, actual: String?, bodySnippet: String?, bodyHash: String?)
    case unexpectedXContentType(expected: String?, actual: String?, bodySnippet: String?, bodyHash: String?)
    case transport(code: Int)
    case invalidResponse
    case cancelled
}

extension HTTPError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .invalidStatusCode(let code):
            return "HTTP status inesperado: \(code)"
        case .unexpectedContentType(let expected, let actual, _, _):
            return "Content-Type inesperado. Esperado: \(expected ?? "-"), recebido: \(actual ?? "-")"
        case .unexpectedXContentType(let expected, let actual, _, _):
            return "X-Content-Type inesperado. Esperado: \(expected ?? "-"), recebido: \(actual ?? "-")"
        case .transport(let code):
            return "Falha de transporte: \(code)"
        case .invalidResponse:
            return "Resposta HTTP inválida"
        case .cancelled:
            return "Requisição cancelada"
        }
    }
}
