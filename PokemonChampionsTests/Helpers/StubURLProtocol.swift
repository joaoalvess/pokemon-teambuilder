import Foundation

private let stubNamespaceHeader = "X-Stub-Namespace"

struct StubbedHTTPSession {
    let namespace: String
    let session: URLSession

    init(namespace: String = UUID().uuidString) {
        self.namespace = namespace
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubURLProtocol.self]
        config.httpAdditionalHeaders = [stubNamespaceHeader: namespace]
        self.session = URLSession(configuration: config)
    }

    func clear() {
        StubHandlerRegistry.shared.clear(namespace: namespace)
    }

    func setResponse(_ response: HTTPURLResponse, data: Data, for url: URL) {
        StubHandlerRegistry.shared.setResponse(response, data: data, for: url, namespace: namespace)
    }

    func setError(_ error: any Error, for url: URL) {
        StubHandlerRegistry.shared.setError(error, for: url, namespace: namespace)
    }
}

final class StubHandlerRegistry: @unchecked Sendable {
    private let lock = NSLock()
    private var responses: [String: [URL: (HTTPURLResponse, Data)]] = [:]
    private var errors: [String: [URL: any Error]] = [:]

    static let shared = StubHandlerRegistry()

    func setResponse(_ response: HTTPURLResponse, data: Data, for url: URL, namespace: String) {
        lock.withLock {
            var namespaceResponses = responses[namespace] ?? [:]
            namespaceResponses[url] = (response, data)
            responses[namespace] = namespaceResponses

            var namespaceErrors = errors[namespace] ?? [:]
            namespaceErrors.removeValue(forKey: url)
            errors[namespace] = namespaceErrors
        }
    }

    func setError(_ error: any Error, for url: URL, namespace: String) {
        lock.withLock {
            var namespaceErrors = errors[namespace] ?? [:]
            namespaceErrors[url] = error
            errors[namespace] = namespaceErrors

            var namespaceResponses = responses[namespace] ?? [:]
            namespaceResponses.removeValue(forKey: url)
            responses[namespace] = namespaceResponses
        }
    }

    func response(for url: URL, namespace: String) -> (HTTPURLResponse, Data)? {
        lock.withLock { responses[namespace]?[url] }
    }

    func error(for url: URL, namespace: String) -> (any Error)? {
        lock.withLock { errors[namespace]?[url] }
    }

    func clear(namespace: String) {
        lock.withLock {
            responses.removeValue(forKey: namespace)
            errors.removeValue(forKey: namespace)
        }
    }
}

final class StubURLProtocol: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url else {
            client?.urlProtocol(self, didFailWithError: URLError(.badURL))
            return
        }
        let namespace = request.value(forHTTPHeaderField: stubNamespaceHeader) ?? "default"
        if let error = StubHandlerRegistry.shared.error(for: url, namespace: namespace) {
            client?.urlProtocol(self, didFailWithError: error)
            return
        }
        guard let (response, data) = StubHandlerRegistry.shared.response(for: url, namespace: namespace) else {
            client?.urlProtocol(self, didFailWithError: URLError(.resourceUnavailable))
            return
        }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

func makeTestURLSession() -> URLSession {
    StubbedHTTPSession().session
}
