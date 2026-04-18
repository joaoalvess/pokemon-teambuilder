import Foundation
import Testing
@testable import PokemonChampions

@Suite("TopTeamsScreenModel", .serialized)
struct TopTeamsScreenModelTests {
    private func makeStore(
        clock: @Sendable @escaping () -> Date
    ) throws -> ParsedSnapshotStore {
        let dir = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString, directoryHint: .isDirectory)
        return try ParsedSnapshotStore(directory: dir, clock: clock)
    }

    private func makeClient(store: ParsedSnapshotStore, stub: StubbedHTTPSession) -> TopTeamsClient {
        TopTeamsClient(
            httpClient: HTTPClient(session: stub.session),
            snapshotStore: store,
            logger: AppLogger(subsystem: "tests.TopTeamsScreenModel")
        )
    }

    private func sampleSnapshot() -> TopTeamsSnapshot {
        TopTeamsSnapshot(
            formatCode: "championstournaments",
            formatLabel: "Legacy Top Teams",
            sourceURL: Endpoint.topTeamsHTML.url,
            teams: [
                TopTeamPreview(
                    ranking: 99,
                    author: "Legacy Player",
                    authorId: "legacy",
                    record: "5 - 5 - 0",
                    wins: 5,
                    losses: 5,
                    ties: 0,
                    tournamentId: "legacy-tour",
                    tournamentLabel: "Legacy Cup",
                    fullIndex: 0,
                    sourceURL: URL(string: "https://example.com/legacy")!,
                    spotlightClass: "is-spotlight-standard",
                    archetypes: ["sand"],
                    pokemon: [
                        TopTeamPreviewPokemon(name: "Tyranitar", item: "Smooth Rock", spriteKey: SpriteKey("tyranitar")),
                        TopTeamPreviewPokemon(name: "Excadrill", item: "Focus Sash", spriteKey: SpriteKey("excadrill"))
                    ]
                )
            ]
        )
    }

    @MainActor
    @Test("stale cache appears first and refresh replaces content")
    func staleCacheShowsThenRefreshes() async throws {
        let stub = StubbedHTTPSession()
        stub.clear()
        let clock = TimeShift(start: Date(timeIntervalSince1970: 1_700_000_000))
        let store = try makeStore(clock: { clock.now })
        try await store.save(sampleSnapshot(), for: Endpoint.topTeamsHTML.cacheKey, policy: .topTeams, provenance: .embeddedPayload)
        clock.advance(by: CachePolicy.topTeams.ttl + 1)

        let body = try FixtureLoader.data(named: "topteams-embedded.html")
        let response = HTTPURLResponse(
            url: Endpoint.topTeamsHTML.url,
            statusCode: 200,
            httpVersion: "HTTP/1.1",
            headerFields: ["Content-Type": "text/html; charset=utf-8"]
        )!
        stub.setResponse(response, data: body, for: Endpoint.topTeamsHTML.url)

        let model = TopTeamsScreenModel(client: makeClient(store: store, stub: stub))

        await model.load()
        #expect(model.state.content?.teams.first?.author == "Legacy Player")
        #expect(model.state.isStale == true)

        for _ in 0..<50 where model.state.content?.teams.count != 2 {
            try? await Task.sleep(nanoseconds: 20_000_000)
        }

        #expect(model.state.content?.teams.count == 2)
        #expect(model.state.content?.teams.first?.author == "Player One")
        #expect(model.snapshotProvenance == .embeddedPayload)
        #expect(model.state.isStale == false)
        #expect(model.state.errorBanner == nil)
    }

    @MainActor
    @Test("refresh failure preserves content")
    func refreshFailurePreservesContent() async throws {
        let stub = StubbedHTTPSession()
        stub.clear()
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        let store = try makeStore(clock: { now })
        try await store.save(sampleSnapshot(), for: Endpoint.topTeamsHTML.cacheKey, policy: .topTeams, provenance: .embeddedPayload)
        let model = TopTeamsScreenModel(client: makeClient(store: store, stub: stub))

        await model.load()
        stub.setError(URLError(.timedOut), for: Endpoint.topTeamsHTML.url)

        await model.refresh()

        #expect(model.state.content?.teams.first?.author == "Legacy Player")
        #expect(model.state.errorBanner?.kind == .network)
    }

    @MainActor
    @Test("SSR fallback provenance is exposed to the UI")
    func fallbackProvenanceIsExposed() async throws {
        let stub = StubbedHTTPSession()
        stub.clear()
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        let store = try makeStore(clock: { now })
        let body = try FixtureLoader.data(named: "topteams-assignment-malformed.html")
        let response = HTTPURLResponse(
            url: Endpoint.topTeamsHTML.url,
            statusCode: 200,
            httpVersion: "HTTP/1.1",
            headerFields: ["Content-Type": "text/html; charset=utf-8"]
        )!
        stub.setResponse(response, data: body, for: Endpoint.topTeamsHTML.url)

        let model = TopTeamsScreenModel(client: makeClient(store: store, stub: stub))

        await model.load()

        #expect(model.snapshotProvenance == .ssrFallback)
        #expect(model.showsArchetypeFilters == false)
        #expect(model.state.content?.teams.first?.pokemon.first?.item == nil)
        #expect(model.state.errorBanner == nil)
    }
}
