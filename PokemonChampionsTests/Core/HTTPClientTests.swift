import Foundation
import Testing
@testable import PokemonChampions

@Suite("HTTPClient", .serialized)
struct HTTPClientTests {
    let stub: StubbedHTTPSession
    let client: HTTPClient

    init() {
        self.stub = StubbedHTTPSession()
        self.stub.clear()
        self.client = HTTPClient(session: stub.session)
    }

    @Test("200 com markdown e x-content-type retorna body intacto")
    func succeedsOnValidMarkdownResponse() async throws {
        let url = Endpoint.pokedexIndex.url
        let response = HTTPURLResponse(
            url: url,
            statusCode: 200,
            httpVersion: "HTTP/1.1",
            headerFields: [
                "Content-Type": "text/markdown; charset=utf-8",
                "X-Content-Type": "pokemon-format-index"
            ]
        )!
        let body = Data("# Top 50 Pokemon by Usage\n".utf8)
        stub.setResponse(response, data: body, for: url)

        let (data, http) = try await client.get(.pokedexIndex)

        #expect(http.statusCode == 200)
        #expect(data == body)
    }

    @Test("404 HTML vira invalidStatusCode, não passa pelo parse")
    func failsOn404WithHTML() async {
        let url = Endpoint.pokedexIndex.url
        let response = HTTPURLResponse(
            url: url,
            statusCode: 404,
            httpVersion: "HTTP/1.1",
            headerFields: ["Content-Type": "text/html"]
        )!
        stub.setResponse(response, data: Data("Not found".utf8), for: url)

        await #expect(throws: HTTPError.invalidStatusCode(404)) {
            _ = try await client.get(.pokedexIndex)
        }
    }

    @Test("200 com content-type errado vira unexpectedContentType")
    func failsOnUnexpectedContentType() async {
        let url = Endpoint.pokedexIndex.url
        let response = HTTPURLResponse(
            url: url,
            statusCode: 200,
            httpVersion: "HTTP/1.1",
            headerFields: ["Content-Type": "text/html"]
        )!
        stub.setResponse(response, data: Data("<html>".utf8), for: url)

        await #expect(throws: HTTPError.self) {
            _ = try await client.get(.pokedexIndex)
        }
    }

    @Test("URLError.cancelled propaga como CancellationError")
    func propagatesCancellation() async {
        let url = Endpoint.pokedexIndex.url
        stub.setError(URLError(.cancelled), for: url)

        await #expect(throws: CancellationError.self) {
            _ = try await client.get(.pokedexIndex)
        }
    }

    @Test("URLError de rede vira HTTPError.transport")
    func mapsTransportError() async {
        let url = Endpoint.pokedexIndex.url
        stub.setError(URLError(.notConnectedToInternet), for: url)

        await #expect(throws: HTTPError.self) {
            _ = try await client.get(.pokedexIndex)
        }
    }

    @Test("pokemon detail funciona com slug hifenizado")
    func pokemonDetailSucceedsForHyphenatedSlug() async throws {
        let slug = PokemonSlug("Ninetales-Alola")
        let url = Endpoint.pokemonDetail(slug).url
        let response = HTTPURLResponse(
            url: url,
            statusCode: 200,
            httpVersion: "HTTP/1.1",
            headerFields: [
                "Content-Type": "text/markdown; charset=utf-8",
                "X-Content-Type": "pokemon-usage-statistics"
            ]
        )!
        stub.setResponse(response, data: Data("# Ninetales".utf8), for: url)

        let (_, http) = try await client.get(.pokemonDetail(slug))
        #expect(http.statusCode == 200)
        #expect(url.absoluteString.contains("Ninetales-Alola"))
    }
}
