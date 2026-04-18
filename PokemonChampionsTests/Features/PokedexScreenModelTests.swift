import Foundation
import Testing
@testable import PokemonChampions

@Suite("PokedexScreenModel", .serialized)
struct PokedexScreenModelTests {
    private func makeStore(
        clock: @Sendable @escaping () -> Date
    ) throws -> ParsedSnapshotStore {
        let dir = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString, directoryHint: .isDirectory)
        return try ParsedSnapshotStore(directory: dir, clock: clock)
    }

    private func makeClient(store: ParsedSnapshotStore, stub: StubbedHTTPSession) -> PikalyticsAIClient {
        PikalyticsAIClient(
            httpClient: HTTPClient(session: stub.session),
            snapshotStore: store,
            logger: AppLogger(subsystem: "tests.PokedexScreenModel")
        )
    }

    private func sampleSnapshot() -> PokedexSnapshot {
        PokedexSnapshot(
            formatCode: "championstournaments",
            formatLabel: "Legacy Format",
            game: "Pokemon Scarlet Violet",
            dataDate: "2026-01",
            standardUIURL: URL(string: "https://www.pikalytics.com/pokedex/championstournaments")!,
            items: [
                PokedexEntry(
                    rank: 1,
                    pokemonName: "Legacymon",
                    usagePercent: 99.0,
                    webPageURL: URL(string: "https://example.com/legacy")!,
                    aiDataURL: URL(string: "https://example.com/legacy-ai")!,
                    slug: PokemonSlug("Legacymon")
                )
            ]
        )
    }

    @MainActor
    @Test("fresh cache evita rede durante load")
    func freshCacheAvoidsNetwork() async throws {
        let stub = StubbedHTTPSession()
        stub.clear()
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        let store = try makeStore(clock: { now })
        try await store.save(sampleSnapshot(), for: Endpoint.pokedexIndex.cacheKey, policy: .pokedexIndex, provenance: .embeddedPayload)
        let model = PokedexScreenModel(client: makeClient(store: store, stub: stub))

        await model.load()

        #expect(model.state.content?.items.first?.pokemonName == "Legacymon")
        #expect(model.state.isStale == false)
        #expect(model.state.errorBanner == nil)
    }

    @MainActor
    @Test("stale cache aparece primeiro e depois refresh substitui o conteudo")
    func staleCacheShowsThenRefreshes() async throws {
        let stub = StubbedHTTPSession()
        stub.clear()
        let clock = TimeShift(start: Date(timeIntervalSince1970: 1_700_000_000))
        let store = try makeStore(clock: { clock.now })
        try await store.save(sampleSnapshot(), for: Endpoint.pokedexIndex.cacheKey, policy: .pokedexIndex, provenance: .embeddedPayload)
        clock.advance(by: CachePolicy.pokedexIndex.ttl + 1)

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

        let model = PokedexScreenModel(client: makeClient(store: store, stub: stub))

        await model.load()
        #expect(model.state.content?.items.first?.pokemonName == "Legacymon")
        #expect(model.state.isStale == true)

        for _ in 0..<50 where model.state.content?.items.count != 50 {
            try? await Task.sleep(nanoseconds: 20_000_000)
        }

        #expect(model.state.content?.items.count == 50)
        #expect(model.state.content?.items.first?.pokemonName == "Incineroar")
        #expect(model.state.isStale == false)
        #expect(model.state.errorBanner == nil)
    }

    @MainActor
    @Test("refresh falho preserva conteudo e preenche errorBanner")
    func refreshFailurePreservesContent() async throws {
        let stub = StubbedHTTPSession()
        stub.clear()
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        let store = try makeStore(clock: { now })
        try await store.save(sampleSnapshot(), for: Endpoint.pokedexIndex.cacheKey, policy: .pokedexIndex, provenance: .embeddedPayload)
        let model = PokedexScreenModel(client: makeClient(store: store, stub: stub))

        await model.load()
        stub.setError(URLError(.timedOut), for: Endpoint.pokedexIndex.url)

        await model.refresh()

        #expect(model.state.content?.items.first?.pokemonName == "Legacymon")
        #expect(model.state.errorBanner?.kind == .network)
    }

    @MainActor
    @Test("cancelamento durante load nao cria erro visivel")
    func cancellationDoesNotSurfaceError() async throws {
        let stub = StubbedHTTPSession()
        stub.clear()
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        let store = try makeStore(clock: { now })
        stub.setError(URLError(.cancelled), for: Endpoint.pokedexIndex.url)
        let model = PokedexScreenModel(client: makeClient(store: store, stub: stub))

        await model.load()

        #expect(model.state.content == nil)
        #expect(model.state.errorBanner == nil)
        #expect(model.state.isBusy == false)
    }
}
