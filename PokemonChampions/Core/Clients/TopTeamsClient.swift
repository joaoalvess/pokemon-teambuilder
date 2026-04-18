import Foundation

nonisolated struct TopTeamsClient: Sendable {
    nonisolated struct RefreshResult: Sendable {
        let snapshot: TopTeamsSnapshot
        let provenance: SnapshotProvenance
    }

    private let httpClient: HTTPClient
    private let snapshotStore: ParsedSnapshotStore
    private let logger: AppLogger
    private let payloadExtractor: TopTeamsPayloadExtractor
    private let embeddedPayloadParser: TopTeamsEmbeddedPayloadParser
    private let ssrParser: TopTeamsSSRParser

    init(
        httpClient: HTTPClient,
        snapshotStore: ParsedSnapshotStore,
        logger: AppLogger = AppLogger(),
        payloadExtractor: TopTeamsPayloadExtractor = TopTeamsPayloadExtractor(),
        embeddedPayloadParser: TopTeamsEmbeddedPayloadParser = TopTeamsEmbeddedPayloadParser(),
        ssrParser: TopTeamsSSRParser = TopTeamsSSRParser()
    ) {
        self.httpClient = httpClient
        self.snapshotStore = snapshotStore
        self.logger = logger
        self.payloadExtractor = payloadExtractor
        self.embeddedPayloadParser = embeddedPayloadParser
        self.ssrParser = ssrParser
    }

    nonisolated func cachedTopTeams() async throws -> ParsedSnapshotStore.LoadResult<TopTeamsSnapshot>? {
        let result = try await snapshotStore.loadIncludingExpired(TopTeamsSnapshot.self, for: Endpoint.topTeamsHTML.cacheKey)
        logCacheResult(result, key: Endpoint.topTeamsHTML.cacheKey)
        return result
    }

    nonisolated func refreshTopTeams() async throws -> RefreshResult {
        logger.endpointRequested(.topTeamsHTML)
        let requestStart = Date()

        let data: Data
        do {
            (data, _) = try await httpClient.get(.topTeamsHTML)
            logger.endpointSucceeded(
                .topTeamsHTML,
                bytes: data.count,
                elapsedMs: Date().timeIntervalSince(requestStart) * 1000
            )
        } catch {
            logger.endpointFailed(.topTeamsHTML, error: error)
            throw error
        }

        let html = String(decoding: data, as: UTF8.self)
        let bodySnippet = String(decoding: data.prefix(160), as: UTF8.self)

        if let snapshot = parseEmbedded(html: html, bodySnippet: bodySnippet) {
            await saveCache(snapshot: snapshot, provenance: .embeddedPayload)
            return RefreshResult(snapshot: snapshot, provenance: .embeddedPayload)
        }

        logger.parseStarted(label: "TopTeamsSSRParser")
        let fallbackStart = Date()
        let snapshot: TopTeamsSnapshot
        do {
            snapshot = try ssrParser.parse(html)
            logger.parseFinished(
                label: "TopTeamsSSRParser",
                elapsedMs: Date().timeIntervalSince(fallbackStart) * 1000
            )
        } catch {
            logger.parseFailed(
                label: "TopTeamsSSRParser",
                error: error,
                bodySnippet: bodySnippet
            )
            throw error
        }

        await saveCache(snapshot: snapshot, provenance: .ssrFallback)
        return RefreshResult(snapshot: snapshot, provenance: .ssrFallback)
    }

    private nonisolated func parseEmbedded(html: String, bodySnippet: String) -> TopTeamsSnapshot? {
        logger.parseStarted(label: "TopTeamsEmbeddedPayloadParser")
        let parseStart = Date()
        do {
            let payload = try payloadExtractor.extract(from: html)
            let snapshot = try embeddedPayloadParser.parse(payload)
            logger.parseFinished(
                label: "TopTeamsEmbeddedPayloadParser",
                elapsedMs: Date().timeIntervalSince(parseStart) * 1000
            )
            return snapshot
        } catch {
            logger.parseFailed(
                label: "TopTeamsEmbeddedPayloadParser",
                error: error,
                bodySnippet: bodySnippet
            )
            logger.contractWarning("TopTeams embedded payload unavailable or invalid; falling back to SSR")
            return nil
        }
    }

    private nonisolated func saveCache(snapshot: TopTeamsSnapshot, provenance: SnapshotProvenance) async {
        do {
            try await snapshotStore.save(
                snapshot,
                for: Endpoint.topTeamsHTML.cacheKey,
                policy: .topTeams,
                provenance: provenance
            )
            logger.cacheSaved(key: Endpoint.topTeamsHTML.cacheKey, provenance: provenance)
        } catch {
            logger.cacheSaveFailed(key: Endpoint.topTeamsHTML.cacheKey, error: error)
        }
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
