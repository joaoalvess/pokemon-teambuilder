import Foundation
import Testing
@testable import PokemonChampions

@Suite("PokemonDetailScreenModel", .serialized)
struct PokemonDetailScreenModelTests {
    private func makeStore() throws -> ParsedSnapshotStore {
        let dir = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString, directoryHint: .isDirectory)
        return try ParsedSnapshotStore(directory: dir)
    }

    private func makeClient(store: ParsedSnapshotStore, stub: StubbedHTTPSession) -> PikalyticsAIClient {
        PikalyticsAIClient(
            httpClient: HTTPClient(session: stub.session),
            snapshotStore: store,
            logger: AppLogger(subsystem: "tests.PokemonDetailScreenModel")
        )
    }

    @MainActor
    @Test("404 no detalhe vira erro de Pokemon nao encontrado")
    func notFoundMapsToUserFacingError() async throws {
        let stub = StubbedHTTPSession()
        stub.clear()
        let store = try makeStore()
        let slug = PokemonSlug("Missingno")
        let response = HTTPURLResponse(
            url: Endpoint.pokemonDetail(slug).url,
            statusCode: 404,
            httpVersion: "HTTP/1.1",
            headerFields: ["Content-Type": "text/html"]
        )!
        stub.setResponse(response, data: Data("<html>missing</html>".utf8), for: Endpoint.pokemonDetail(slug).url)
        let model = PokemonDetailScreenModel(slug: slug, client: makeClient(store: store, stub: stub))

        await model.load()

        #expect(model.state.content == nil)
        #expect(model.state.errorBanner?.title == "Pokemon nao encontrado")
        #expect(model.state.errorBanner?.kind == .contract)
    }
}
