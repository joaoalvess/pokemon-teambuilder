import Foundation
import Testing
@testable import PokemonChampions

@Suite("ResponseValidator")
struct ResponseValidatorTests {
    private func response(
        _ headers: [String: String],
        status: Int = 200,
        url: URL = URL(string: "https://example.com")!
    ) -> HTTPURLResponse {
        HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: headers)!
    }

    @Test("aceita markdown com charset e x-content-type correto")
    func acceptsMarkdownWithCharset() throws {
        let r = response([
            "Content-Type": "text/markdown; charset=utf-8",
            "X-Content-Type": "pokemon-format-index"
        ])
        try ResponseValidator.validate(response: r, data: Data(), for: .pokedexIndex)
    }

    @Test("rejeita HTML quando espera markdown")
    func rejectsHTMLWhenMarkdownExpected() {
        let r = response(["Content-Type": "text/html"])
        let body = Data("<html>changed</html>".utf8)

        #expect(throws: HTTPError.self) {
            try ResponseValidator.validate(response: r, data: body, for: .pokedexIndex)
        }

        do {
            try ResponseValidator.validate(response: r, data: body, for: .pokedexIndex)
            Issue.record("Expected unexpectedContentType")
        } catch let HTTPError.unexpectedContentType(expected, actual, snippet, hash) {
            #expect(expected == "text/markdown")
            #expect(actual == "text/html")
            #expect(snippet == "<html>changed</html>")
            #expect(hash == "a4d2a04461a1ba1df0b5bf30459a623a4999054450a355d8cae1cae99d9e1a44")
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }

    @Test("rejeita quando x-content-type está ausente")
    func rejectsMissingXContentType() {
        let r = response(["Content-Type": "text/markdown"])
        #expect(throws: HTTPError.self) {
            try ResponseValidator.validate(response: r, data: Data("body".utf8), for: .pokedexIndex)
        }
    }

    @Test("aceita pokemon detail com x-content-type correto")
    func acceptsPokemonDetailXContentType() throws {
        let r = response([
            "Content-Type": "text/markdown",
            "X-Content-Type": "pokemon-usage-statistics"
        ])
        try ResponseValidator.validate(response: r, data: Data(), for: .pokemonDetail(PokemonSlug("Incineroar")))
    }

    @Test("rejeita 404")
    func rejects404() {
        let r = response(["Content-Type": "text/markdown"], status: 404)
        #expect(throws: HTTPError.invalidStatusCode(404)) {
            try ResponseValidator.validate(response: r, data: Data(), for: .pokedexIndex)
        }
    }

    @Test("matchesContentType é case-insensitive e ignora charset")
    func matchesContentTypeCases() {
        #expect(ResponseValidator.matchesContentType("TEXT/MARKDOWN", expected: "text/markdown"))
        #expect(ResponseValidator.matchesContentType("text/markdown; charset=utf-8", expected: "text/markdown"))
        #expect(!ResponseValidator.matchesContentType("text/html", expected: "text/markdown"))
        #expect(!ResponseValidator.matchesContentType(nil, expected: "text/markdown"))
    }

    @Test("top teams só precisa de content-type HTML")
    func topTeamsAcceptsHTMLWithoutXHeader() throws {
        let r = response(["Content-Type": "text/html; charset=utf-8"])
        try ResponseValidator.validate(response: r, data: Data(), for: .topTeamsHTML)
    }

    @Test("sprite aceita image/png sem x-content-type")
    func spriteAcceptsImagePNG() throws {
        let r = response(["Content-Type": "image/png"])
        try ResponseValidator.validate(response: r, data: Data(), for: .sprite(SpriteKey("incineroar")))
    }
}
