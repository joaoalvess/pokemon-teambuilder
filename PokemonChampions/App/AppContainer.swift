import Foundation
import Observation

@Observable
final class AppContainer {
    let httpClient: HTTPClient
    let snapshotStore: ParsedSnapshotStore
    let pikalyticsAIClient: PikalyticsAIClient
    let topTeamsClient: TopTeamsClient
    let logger: AppLogger

    init() {
        self.httpClient = HTTPClient()
        self.logger = AppLogger()
        do {
            self.snapshotStore = try ParsedSnapshotStore()
        } catch {
            fatalError("ParsedSnapshotStore init failed: \(error)")
        }
        self.pikalyticsAIClient = PikalyticsAIClient(
            httpClient: httpClient,
            snapshotStore: snapshotStore,
            logger: logger
        )
        self.topTeamsClient = TopTeamsClient(
            httpClient: httpClient,
            snapshotStore: snapshotStore,
            logger: logger
        )
        logger.appLifecycle("AppContainer initialized")
    }
}
