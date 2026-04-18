import Foundation
import Observation

@MainActor
@Observable
final class PokemonDetailScreenModel {
    let slug: PokemonSlug
    var state = ResourceState<PokemonDetail>()

    @ObservationIgnored private let client: PikalyticsAIClient
    @ObservationIgnored private var didLoad = false
    @ObservationIgnored private var refreshTask: Task<Void, Never>?

    init(slug: PokemonSlug, client: PikalyticsAIClient) {
        self.slug = slug
        self.client = client
    }

    deinit {
        refreshTask?.cancel()
    }

    func load() async {
        guard !didLoad else { return }
        didLoad = true

        do {
            if let cached = try await client.cachedPokemonDetail(slug: slug) {
                applyCached(cached)
                if cached.isStale {
                    scheduleBackgroundRefresh()
                }
                return
            }
        } catch is CancellationError {
            return
        } catch {
            state.errorBanner = DisplayableError.from(error, context: .pokemonDetail(slug))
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

    private func applyCached(_ result: ParsedSnapshotStore.LoadResult<PokemonDetail>) {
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
            let detail = try await client.refreshPokemonDetail(slug: slug)
            state.content = detail
            state.isStale = false
            state.lastUpdated = Date()
            state.errorBanner = nil
        } catch is CancellationError {
            return
        } catch {
            state.errorBanner = DisplayableError.from(error, context: .pokemonDetail(slug))
        }
    }
}
