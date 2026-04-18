import Foundation
import CryptoKit

nonisolated enum ResponseValidator {
    nonisolated static func validate(response: HTTPURLResponse, data: Data, for endpoint: Endpoint) throws {
        guard (200..<300).contains(response.statusCode) else {
            throw HTTPError.invalidStatusCode(response.statusCode)
        }

        if let expected = endpoint.expectedContentType {
            let actual = response.value(forHTTPHeaderField: "Content-Type")
            guard matchesContentType(actual, expected: expected) else {
                let metadata = bodyMetadata(for: data)
                throw HTTPError.unexpectedContentType(
                    expected: expected,
                    actual: actual,
                    bodySnippet: metadata.snippet,
                    bodyHash: metadata.hash
                )
            }
        }

        if let expectedX = endpoint.expectedXContentType {
            let actualX = response.value(forHTTPHeaderField: "X-Content-Type")
            guard actualX?.lowercased() == expectedX.lowercased() else {
                let metadata = bodyMetadata(for: data)
                throw HTTPError.unexpectedXContentType(
                    expected: expectedX,
                    actual: actualX,
                    bodySnippet: metadata.snippet,
                    bodyHash: metadata.hash
                )
            }
        }
    }

    nonisolated static func matchesContentType(_ actual: String?, expected: String) -> Bool {
        guard let actual else { return false }
        let normalizedActual = actual
            .split(separator: ";")
            .first
            .map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
            ?? actual.lowercased()
        return normalizedActual == expected.lowercased()
    }

    private nonisolated static func bodyMetadata(for data: Data) -> (snippet: String, hash: String) {
        let snippet = String(decoding: data.prefix(160), as: UTF8.self)
            .replacingOccurrences(of: "\n", with: "\\n")
        let hash = SHA256.hash(data: data).compactMap { String(format: "%02x", $0) }.joined()
        return (snippet, hash)
    }
}
