import Foundation

actor HTTPClient {
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func get(_ endpoint: Endpoint) async throws -> (Data, HTTPURLResponse) {
        var request = URLRequest(url: endpoint.url)
        request.httpMethod = "GET"

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch is CancellationError {
            throw CancellationError()
        } catch let urlError as URLError where urlError.code == .cancelled {
            throw CancellationError()
        } catch let urlError as URLError {
            throw HTTPError.transport(code: urlError.errorCode)
        }

        guard let http = response as? HTTPURLResponse else {
            throw HTTPError.invalidResponse
        }

        try ResponseValidator.validate(response: http, data: data, for: endpoint)
        return (data, http)
    }
}
