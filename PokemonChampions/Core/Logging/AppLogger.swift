import Foundation
import OSLog

nonisolated struct AppLogger: Sendable {
    private let network: Logger
    private let cache: Logger
    private let parse: Logger
    private let contract: Logger
    private let app: Logger

    init(subsystem: String = "com.joaoalvess.PokemonChampions") {
        self.network = Logger(subsystem: subsystem, category: "network")
        self.cache = Logger(subsystem: subsystem, category: "cache")
        self.parse = Logger(subsystem: subsystem, category: "parse")
        self.contract = Logger(subsystem: subsystem, category: "contract")
        self.app = Logger(subsystem: subsystem, category: "app")
    }

    func endpointRequested(_ endpoint: Endpoint) {
        network.info("GET \(endpoint.logName, privacy: .public)")
    }

    func endpointSucceeded(_ endpoint: Endpoint, bytes: Int, elapsedMs: Double) {
        network.info("OK \(endpoint.logName, privacy: .public) bytes=\(bytes) elapsedMs=\(elapsedMs, format: .fixed(precision: 1))")
    }

    func endpointFailed(_ endpoint: Endpoint, error: any Error) {
        network.error("FAIL \(endpoint.logName, privacy: .public) error=\(String(describing: error), privacy: .public)")
    }

    func cacheHit(key: String, provenance: SnapshotProvenance, stale: Bool) {
        cache.info("HIT key=\(key, privacy: .public) provenance=\(provenance.rawValue, privacy: .public) stale=\(stale)")
    }

    func cacheMiss(key: String) {
        cache.info("MISS key=\(key, privacy: .public)")
    }

    func cacheSaved(key: String, provenance: SnapshotProvenance) {
        cache.info("SAVED key=\(key, privacy: .public) provenance=\(provenance.rawValue, privacy: .public)")
    }

    func cacheSaveFailed(key: String, error: any Error) {
        cache.error("SAVE_FAIL key=\(key, privacy: .public) error=\(String(describing: error), privacy: .public)")
    }

    func parseStarted(label: String) {
        parse.info("start \(label, privacy: .public)")
    }

    func parseFinished(label: String, elapsedMs: Double) {
        parse.info("ok \(label, privacy: .public) elapsedMs=\(elapsedMs, format: .fixed(precision: 1))")
    }

    func parseFailed(label: String, error: any Error, bodySnippet: String? = nil) {
        parse.error("fail \(label, privacy: .public) error=\(String(describing: error), privacy: .public) snippet=\(bodySnippet ?? "-", privacy: .public)")
    }

    func contractWarning(_ message: String) {
        contract.warning("\(message, privacy: .public)")
    }

    func appLifecycle(_ message: String) {
        app.info("\(message, privacy: .public)")
    }
}
