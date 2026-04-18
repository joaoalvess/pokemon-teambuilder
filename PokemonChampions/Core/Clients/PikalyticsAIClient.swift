import Foundation

nonisolated struct PikalyticsAIClient: Sendable {
    private let httpClient: HTTPClient
    private let snapshotStore: ParsedSnapshotStore
    private let logger: AppLogger
    private let pokedexIndexParser: PokedexIndexMarkdownParser
    private let pokemonDetailParser: PokemonDetailMarkdownParser

    init(
        httpClient: HTTPClient,
        snapshotStore: ParsedSnapshotStore,
        logger: AppLogger = AppLogger(),
        pokedexIndexParser: PokedexIndexMarkdownParser = PokedexIndexMarkdownParser(),
        pokemonDetailParser: PokemonDetailMarkdownParser = PokemonDetailMarkdownParser()
    ) {
        self.httpClient = httpClient
        self.snapshotStore = snapshotStore
        self.logger = logger
        self.pokedexIndexParser = pokedexIndexParser
        self.pokemonDetailParser = pokemonDetailParser
    }

    nonisolated func cachedPokedexIndex() async throws -> ParsedSnapshotStore.LoadResult<PokedexSnapshot>? {
        let result = try await snapshotStore.loadIncludingExpired(PokedexSnapshot.self, for: Endpoint.pokedexIndex.cacheKey)
        logCacheResult(result, key: Endpoint.pokedexIndex.cacheKey)
        return result
    }

    nonisolated func refreshPokedexIndex() async throws -> PokedexSnapshot {
        try await refresh(
            endpoint: .pokedexIndex,
            policy: .pokedexIndex,
            label: "PokedexIndexMarkdownParser",
            parser: pokedexIndexParser.parse
        )
    }

    nonisolated func cachedPokemonDetail(slug: PokemonSlug) async throws -> ParsedSnapshotStore.LoadResult<PokemonDetail>? {
        let key = Endpoint.pokemonDetail(slug).cacheKey
        let result = try await snapshotStore.loadIncludingExpired(PokemonDetail.self, for: key)
        logCacheResult(result, key: key)
        return result
    }

    nonisolated func refreshPokemonDetail(slug: PokemonSlug) async throws -> PokemonDetail {
        try await refresh(
            endpoint: .pokemonDetail(slug),
            policy: .pokemonDetail,
            label: "PokemonDetailMarkdownParser",
            parser: pokemonDetailParser.parse
        )
    }

    private nonisolated func refresh<Value: Codable & Sendable>(
        endpoint: Endpoint,
        policy: CachePolicy,
        label: String,
        parser: (String) throws -> Value
    ) async throws -> Value {
        logger.endpointRequested(endpoint)
        let requestStart = Date()

        let data: Data
        do {
            (data, _) = try await httpClient.get(endpoint)
            logger.endpointSucceeded(
                endpoint,
                bytes: data.count,
                elapsedMs: Date().timeIntervalSince(requestStart) * 1000
            )
        } catch {
            logger.endpointFailed(endpoint, error: error)
            throw error
        }

        logger.parseStarted(label: label)
        let parseStart = Date()
        let parsed: Value
        do {
            parsed = try parser(String(decoding: data, as: UTF8.self))
            logger.parseFinished(label: label, elapsedMs: Date().timeIntervalSince(parseStart) * 1000)
        } catch {
            logger.parseFailed(
                label: label,
                error: error,
                bodySnippet: String(decoding: data.prefix(160), as: UTF8.self)
            )
            throw error
        }

        do {
            try await snapshotStore.save(
                parsed,
                for: endpoint.cacheKey,
                policy: policy,
                provenance: .embeddedPayload
            )
            logger.cacheSaved(key: endpoint.cacheKey, provenance: .embeddedPayload)
        } catch {
            logger.cacheSaveFailed(key: endpoint.cacheKey, error: error)
        }

        return parsed
    }

    private nonisolated func logCacheResult<Value: Codable & Sendable>(
        _ result: ParsedSnapshotStore.LoadResult<Value>?,
        key: String
    ) {
        if let result {
            logger.cacheHit(key: key, provenance: result.entry.provenance, stale: result.isStale)
        } else {
            logger.cacheMiss(key: key)
        }
    }
}
