import Foundation
import Observation

@MainActor
@Observable
final class TopTeamsScreenModel {
    var state = ResourceState<TopTeamsSnapshot>()
    var searchText: String = ""
    var selectedArchetype: String?
    var selectedTeam: TopTeamPreview?
    var snapshotProvenance: SnapshotProvenance?

    @ObservationIgnored private let client: TopTeamsClient
    @ObservationIgnored private var didLoad = false
    @ObservationIgnored private var refreshTask: Task<Void, Never>?

    init(client: TopTeamsClient) {
        self.client = client
    }

    deinit {
        refreshTask?.cancel()
    }

    var filteredTeams: [TopTeamPreview] {
        guard let teams = state.content?.teams else { return [] }

        let trimmedQuery = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return teams.filter { team in
            let matchesArchetype = selectedArchetype.map { team.archetypes.contains($0) } ?? true
            let matchesQuery: Bool
            if trimmedQuery.isEmpty {
                matchesQuery = true
            } else {
                matchesQuery = team.pokemon.contains {
                    $0.name.localizedCaseInsensitiveContains(trimmedQuery)
                }
            }
            return matchesArchetype && matchesQuery
        }
    }

    var availableArchetypes: [String] {
        guard let teams = state.content?.teams else { return [] }
        return Array(Set(teams.flatMap(\.archetypes)))
            .sorted { lhs, rhs in
                TopTeamsArchetypeLabel.displayName(for: lhs) < TopTeamsArchetypeLabel.displayName(for: rhs)
            }
    }

    var showsArchetypeFilters: Bool {
        !availableArchetypes.isEmpty
    }

    func load() async {
        guard !didLoad else { return }
        didLoad = true

        do {
            if let cached = try await client.cachedTopTeams() {
                applyCached(cached)
                if cached.isStale {
                    scheduleBackgroundRefresh()
                }
                return
            }
        } catch is CancellationError {
            return
        } catch {
            state.errorBanner = DisplayableError.from(error, context: .topTeams)
        }

        await performRefresh(showInitialLoading: true)
    }

    func refresh() async {
        refreshTask?.cancel()
        await performRefresh(showInitialLoading: false)
    }

    func clearArchetypeFilter() {
        selectedArchetype = nil
    }

    private func scheduleBackgroundRefresh() {
        refreshTask?.cancel()
        refreshTask = Task { [weak self] in
            await self?.performRefresh(showInitialLoading: false)
        }
    }

    private func applyCached(_ result: ParsedSnapshotStore.LoadResult<TopTeamsSnapshot>) {
        applySnapshot(result.entry.value, provenance: result.entry.provenance)
        state.isStale = result.isStale
        state.lastUpdated = result.entry.fetchedAt
        state.isInitialLoading = false
        state.isRefreshing = false
        state.errorBanner = nil
    }

    private func applySnapshot(_ snapshot: TopTeamsSnapshot, provenance: SnapshotProvenance) {
        state.content = snapshot
        snapshotProvenance = provenance

        if let selectedArchetype, !snapshot.teams.contains(where: { $0.archetypes.contains(selectedArchetype) }) {
            self.selectedArchetype = nil
        }
        if let selectedTeam, !snapshot.teams.contains(selectedTeam) {
            self.selectedTeam = nil
        }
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
            let result = try await client.refreshTopTeams()
            applySnapshot(result.snapshot, provenance: result.provenance)
            state.isStale = false
            state.lastUpdated = Date()
            state.errorBanner = nil
        } catch is CancellationError {
            return
        } catch {
            state.errorBanner = DisplayableError.from(error, context: .topTeams)
        }
    }
}
