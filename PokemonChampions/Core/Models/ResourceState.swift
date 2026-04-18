import Foundation

nonisolated struct DisplayableError: Error, Sendable, Equatable {
    let title: String
    let message: String
    let kind: Kind

    enum Kind: String, Sendable {
        case network
        case contract
        case parse
        case cache
        case unknown
    }
}

nonisolated struct ResourceState<Value: Sendable>: Sendable {
    var content: Value?
    var isInitialLoading: Bool = false
    var isRefreshing: Bool = false
    var isStale: Bool = false
    var lastUpdated: Date?
    var errorBanner: DisplayableError?

    init(
        content: Value? = nil,
        isInitialLoading: Bool = false,
        isRefreshing: Bool = false,
        isStale: Bool = false,
        lastUpdated: Date? = nil,
        errorBanner: DisplayableError? = nil
    ) {
        self.content = content
        self.isInitialLoading = isInitialLoading
        self.isRefreshing = isRefreshing
        self.isStale = isStale
        self.lastUpdated = lastUpdated
        self.errorBanner = errorBanner
    }

    var hasContent: Bool { content != nil }
    var isBusy: Bool { isInitialLoading || isRefreshing }
}
