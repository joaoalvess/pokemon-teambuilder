import Foundation
import Observation

@MainActor
@Observable
final class PokedexScreenModel {
    var state = ResourceState<PokedexSnapshot>()
    var searchText: String = ""

    @ObservationIgnored private let client: PikalyticsAIClient
    @ObservationIgnored private var didLoad = false
    @ObservationIgnored private var refreshTask: Task<Void, Never>?

    init(client: PikalyticsAIClient) {
        self.client = client
    }

    deinit {
        refreshTask?.cancel()
    }

    var filteredEntries: [PokedexEntry] {
        guard let items = state.content?.items else { return [] }

        let trimmedQuery = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedQuery.isEmpty else { return items }

        return items.filter {
            $0.pokemonName.localizedCaseInsensitiveContains(trimmedQuery) ||
            $0.slug.rawValue.localizedCaseInsensitiveContains(trimmedQuery)
        }
    }

    func load() async {
        guard !didLoad else { return }
        didLoad = true

        do {
            if let cached = try await client.cachedPokedexIndex() {
                applyCached(cached)
                if cached.isStale {
                    scheduleBackgroundRefresh()
                }
                return
            }
        } catch is CancellationError {
            return
        } catch {
            state.errorBanner = DisplayableError.from(error, context: .pokedexIndex)
        }

        await performRefresh(showInitialLoading: true)
    }

    func refresh() async {
        refreshTask?.cancel()
        await performRefresh(showInitialLoading: false)
    }

    private func scheduleBackgroundRefresh() {
        refreshTask?.cancel()
        refreshTask = Task { [weak self] in
            await self?.performRefresh(showInitialLoading: false)
        }
    }

    private func applyCached(_ result: ParsedSnapshotStore.LoadResult<PokedexSnapshot>) {
        state.content = result.entry.value
        state.isStale = result.isStale
        state.lastUpdated = result.entry.fetchedAt
        state.isInitialLoading = false
        state.isRefreshing = false
        state.errorBanner = nil
    }

    private func performRefresh(showInitialLoading: Bool) async {
        if showInitialLoading && !state.hasContent {
            state.isInitialLoading = true
        } else if state.hasContent {
            state.isRefreshing = true
        }

        defer {
            state.isInitialLoading = false
            state.isRefreshing = false
        }

        do {
            let snapshot = try await client.refreshPokedexIndex()
            state.content = snapshot
            state.isStale = false
            state.lastUpdated = Date()
            state.errorBanner = nil
        } catch is CancellationError {
            return
        } catch {
            state.errorBanner = DisplayableError.from(error, context: .pokedexIndex)
        }
    }
}
