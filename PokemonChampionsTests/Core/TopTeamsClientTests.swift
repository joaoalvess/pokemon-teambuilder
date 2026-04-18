import Foundation
import Testing
@testable import PokemonChampions

@Suite("TopTeamsClient", .serialized)
struct TopTeamsClientTests {
    private func makeStore(
        clock: @Sendable @escaping () -> Date = { Date() }
    ) throws -> ParsedSnapshotStore {
        let dir = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString, directoryHint: .isDirectory)
        return try ParsedSnapshotStore(directory: dir, clock: clock)
    }

    private func makeClient(store: ParsedSnapshotStore, stub: StubbedHTTPSession) -> TopTeamsClient {
        TopTeamsClient(
            httpClient: HTTPClient(session: stub.session),
            snapshotStore: store,
            logger: AppLogger(subsystem: "tests.TopTeamsClient")
        )
    }

    @Test("refreshTopTeams prefers embedded payload and saves provenance")
    func refreshPrefersEmbeddedPayload() async throws {
        let stub = StubbedHTTPSession()
        stub.clear()
        let store = try makeStore()
        let client = makeClient(store: store, stub: stub)
        let body = try FixtureLoader.data(named: "topteams-embedded.html")
        let response = HTTPURLResponse(
            url: Endpoint.topTeamsHTML.url,
            statusCode: 200,
            httpVersion: "HTTP/1.1",
            headerFields: ["Content-Type": "text/html; charset=utf-8"]
        )!
        stub.setResponse(response, data: body, for: Endpoint.topTeamsHTML.url)

        let result = try await client.refreshTopTeams()
        let cached = try await client.cachedTopTeams()

        #expect(result.provenance == .embeddedPayload)
        #expect(result.snapshot.teams.first?.author == "Player One")
        #expect(cached?.entry.provenance == .embeddedPayload)
    }

    @Test("refreshTopTeams falls back to SSR on malformed embedded payload")
    func refreshFallsBackToSSR() async throws {
        let stub = StubbedHTTPSession()
        stub.clear()
        let store = try makeStore()
        let client = makeClient(store: store, stub: stub)
        let body = try FixtureLoader.data(named: "topteams-embedded-malformed.html")
        let response = HTTPURLResponse(
            url: Endpoint.topTeamsHTML.url,
            statusCode: 200,
            httpVersion: "HTTP/1.1",
            headerFields: ["Content-Type": "text/html; charset=utf-8"]
        )!
        stub.setResponse(response, data: body, for: Endpoint.topTeamsHTML.url)

        let result = try await client.refreshTopTeams()
        let cached = try await client.cachedTopTeams()

        #expect(result.provenance == .ssrFallback)
        #expect(result.snapshot.teams.first?.author == "SSR One")
        #expect(result.snapshot.teams.first?.pokemon.first?.item == nil)
        #expect(cached?.entry.provenance == .ssrFallback)
    }
}
