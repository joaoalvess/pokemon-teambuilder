import Foundation
import Testing
@testable import PokemonChampions

@Suite("PikalyticsAIClient", .serialized)
struct PikalyticsAIClientTests {
    private func makeStore(
        clock: @Sendable @escaping () -> Date = { Date() }
    ) throws -> ParsedSnapshotStore {
        let dir = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString, directoryHint: .isDirectory)
        return try ParsedSnapshotStore(directory: dir, clock: clock)
    }

    private func makeClient(store: ParsedSnapshotStore, stub: StubbedHTTPSession) -> PikalyticsAIClient {
        PikalyticsAIClient(
            httpClient: HTTPClient(session: stub.session),
            snapshotStore: store,
            logger: AppLogger(subsystem: "tests.PikalyticsAIClient")
        )
    }

    @Test("refreshPokedexIndex salva cache e retorna snapshot parseado")
    func refreshPokedexIndexSavesCache() async throws {
        let stub = StubbedHTTPSession()
        stub.clear()
        let store = try makeStore()
        let client = makeClient(store: store, stub: stub)
        let body = try FixtureLoader.data(named: "pikalytics-ai-pokedex-index.md")
        let response = HTTPURLResponse(
            url: Endpoint.pokedexIndex.url,
            statusCode: 200,
            httpVersion: "HTTP/1.1",
            headerFields: [
                "Content-Type": "text/markdown; charset=utf-8",
                "X-Content-Type": "pokemon-format-index"
            ]
        )!
        stub.setResponse(response, data: body, for: Endpoint.pokedexIndex.url)

        let snapshot = try await client.refreshPokedexIndex()
        let cached = try await client.cachedPokedexIndex()

        #expect(snapshot.items.count == 50)
        #expect(cached?.isStale == false)
        #expect(cached?.entry.value.items.first?.slug == PokemonSlug("Incineroar"))
    }

    @Test("refreshPokemonDetail salva detail em cache por slug")
    func refreshPokemonDetailSavesCache() async throws {
        let stub = StubbedHTTPSession()
        stub.clear()
        let store = try makeStore()
        let client = makeClient(store: store, stub: stub)
        let slug = PokemonSlug("Incineroar")
        let body = try FixtureLoader.data(named: "pikalytics-ai-pokedex-incineroar.md")
        let response = HTTPURLResponse(
            url: Endpoint.pokemonDetail(slug).url,
            statusCode: 200,
            httpVersion: "HTTP/1.1",
            headerFields: [
                "Content-Type": "text/markdown; charset=utf-8",
                "X-Content-Type": "pokemon-usage-statistics"
            ]
        )!
        stub.setResponse(response, data: body, for: Endpoint.pokemonDetail(slug).url)

        let detail = try await client.refreshPokemonDetail(slug: slug)
        let cached = try await client.cachedPokemonDetail(slug: slug)

        #expect(detail.pokemonName == "Incineroar")
        #expect(cached?.isStale == false)
        #expect(cached?.entry.value.baseStats.first { $0.label == "BST" }?.value == 530)
    }
}
