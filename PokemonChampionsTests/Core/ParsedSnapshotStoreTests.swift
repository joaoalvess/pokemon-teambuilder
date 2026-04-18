import Foundation
import Testing
@testable import PokemonChampions

@Suite("ParsedSnapshotStore")
struct ParsedSnapshotStoreTests {
    private func makeStore(
        clock: @Sendable @escaping () -> Date = { Date() }
    ) throws -> ParsedSnapshotStore {
        let dir = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString, directoryHint: .isDirectory)
        return try ParsedSnapshotStore(directory: dir, clock: clock)
    }

    @Test("save + load devolve valor, provenance e fetchedAt")
    func savesAndLoadsBeforeExpiry() async throws {
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        let store = try makeStore(clock: { now })

        try await store.save(
            "hello",
            for: "greeting",
            policy: .pokedexIndex,
            provenance: .embeddedPayload
        )
        let loaded = try await store.load(String.self, for: "greeting")

        #expect(loaded?.value == "hello")
        #expect(loaded?.provenance == .embeddedPayload)
        #expect(loaded?.fetchedAt == now)
    }

    @Test("load retorna nil quando TTL expirou")
    func loadReturnsNilWhenExpired() async throws {
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        let clock = TimeShift(start: start)
        let store = try makeStore(clock: { clock.now })

        try await store.save(
            "hello",
            for: "greeting",
            policy: .topTeams,
            provenance: .embeddedPayload
        )
        clock.advance(by: CachePolicy.topTeams.ttl + 1)

        let loaded = try await store.load(String.self, for: "greeting")
        #expect(loaded == nil)
    }

    @Test("loadIncludingExpired devolve entry com flag stale")
    func loadIncludingExpiredReturnsStaleEntry() async throws {
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        let clock = TimeShift(start: start)
        let store = try makeStore(clock: { clock.now })

        try await store.save(
            "snapshot",
            for: "tt",
            policy: .topTeams,
            provenance: .ssrFallback
        )
        clock.advance(by: CachePolicy.topTeams.ttl + 10)

        let result = try await store.loadIncludingExpired(String.self, for: "tt")
        #expect(result?.entry.value == "snapshot")
        #expect(result?.entry.provenance == .ssrFallback)
        #expect(result?.isStale == true)
    }

    @Test("loadIncludingExpired devolve stale=false dentro do TTL")
    func loadIncludingExpiredReturnsFreshEntry() async throws {
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        let store = try makeStore(clock: { now })

        try await store.save(
            "snapshot",
            for: "tt",
            policy: .topTeams,
            provenance: .embeddedPayload
        )

        let result = try await store.loadIncludingExpired(String.self, for: "tt")
        #expect(result?.isStale == false)
        #expect(result?.entry.provenance == .embeddedPayload)
    }

    @Test("remove apaga o snapshot")
    func removesEntry() async throws {
        let store = try makeStore()
        try await store.save("x", for: "k", policy: .pokedexIndex, provenance: .embeddedPayload)
        try await store.remove(for: "k")
        let loaded = try await store.load(String.self, for: "k")
        #expect(loaded == nil)
    }

    @Test("removeAll limpa todos os snapshots")
    func removesAllEntries() async throws {
        let store = try makeStore()
        try await store.save("a", for: "k1", policy: .pokedexIndex, provenance: .embeddedPayload)
        try await store.save("b", for: "k2", policy: .pokedexIndex, provenance: .embeddedPayload)
        try await store.removeAll()
        let loaded1 = try await store.load(String.self, for: "k1")
        let loaded2 = try await store.load(String.self, for: "k2")
        #expect(loaded1 == nil)
        #expect(loaded2 == nil)
    }
}
