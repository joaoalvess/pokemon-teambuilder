import Foundation

nonisolated enum PikalyticsParseError: Error, Equatable, Sendable {
    case missingSection(String)
    case missingField(String)
    case malformedTable(String)
    case malformedRow(String)
    case invalidValue(String)
    case unexpectedItemCount(label: String, expected: Int, actual: Int)
}

extension PikalyticsParseError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .missingSection(let name):
            return "Secao ausente: \(name)"
        case .missingField(let name):
            return "Campo ausente: \(name)"
        case .malformedTable(let name):
            return "Tabela malformada: \(name)"
        case .malformedRow(let value):
            return "Linha malformada: \(value)"
        case .invalidValue(let value):
            return "Valor invalido: \(value)"
        case .unexpectedItemCount(let label, let expected, let actual):
            return "Quantidade inesperada para \(label): esperado \(expected), recebido \(actual)"
        }
    }
}
