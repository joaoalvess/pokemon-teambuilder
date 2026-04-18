import SwiftUI

struct TopTeamsView: View {
    @State private var screenModel: TopTeamsScreenModel

    init(screenModel: TopTeamsScreenModel) {
        _screenModel = State(initialValue: screenModel)
    }

    var body: some View {
        Group {
            if screenModel.state.isInitialLoading && !screenModel.state.hasContent {
                ProgressView("Carregando Top Teams...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let error = screenModel.state.errorBanner, !screenModel.state.hasContent {
                ErrorStateView(error: error) {
                    Task { await screenModel.refresh() }
                }
            } else if let snapshot = screenModel.state.content {
                List {
                    Section {
                        TopTeamsHeader(
                            snapshot: snapshot,
                            lastUpdated: screenModel.state.lastUpdated,
                            isStale: screenModel.state.isStale,
                            provenance: screenModel.snapshotProvenance
                        )
                    }

                    if let error = screenModel.state.errorBanner {
                        Section {
                            InlineErrorBanner(error: error)
                        }
                    }

                    if screenModel.showsArchetypeFilters {
                        Section("Filtros") {
                            TopTeamsFilterBar(
                                archetypes: screenModel.availableArchetypes,
                                selectedArchetype: screenModel.selectedArchetype,
                                onSelectArchetype: { screenModel.selectedArchetype = $0 }
                            )
                        }
                    }

                    Section {
                        if screenModel.filteredTeams.isEmpty {
                            EmptyStateView(
                                title: "Nenhum time encontrado",
                                message: emptyStateMessage,
                                systemImage: "magnifyingglass"
                            )
                        } else {
                            ForEach(screenModel.filteredTeams) { team in
                                Button {
                                    screenModel.selectedTeam = team
                                } label: {
                                    TeamCard(team: team)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .searchable(text: $screenModel.searchText, prompt: "Buscar Pokemon no time")
                .refreshable {
                    await screenModel.refresh()
                }
                .sheet(item: $screenModel.selectedTeam) { team in
                    TeamDetailSheet(
                        team: team,
                        provenance: screenModel.snapshotProvenance
                    )
                    .presentationDetents([.medium, .large])
                }
            } else {
                EmptyStateView(
                    title: "Sem dados de Top Teams",
                    message: "Puxe para atualizar e tentar de novo.",
                    systemImage: "tray"
                )
            }
        }
        .navigationTitle("Top Teams")
        .task {
            await screenModel.load()
        }
    }

    private var emptyStateMessage: String {
        if screenModel.snapshotProvenance == .ssrFallback {
            return "No modo SSR fallback os filtros por archetype ficam indisponiveis. Ajuste a busca por Pokemon."
        }
        return "Ajuste a busca ou limpe o filtro de archetype para encontrar outros times."
    }
}

private struct TopTeamsHeader: View {
    let snapshot: TopTeamsSnapshot
    let lastUpdated: Date?
    let isStale: Bool
    let provenance: SnapshotProvenance?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(snapshot.formatLabel)
                .font(.headline)

            HStack(spacing: 12) {
                Label("\(snapshot.teams.count) times", systemImage: "person.3")
                if isStale {
                    Label("Cache antigo", systemImage: "clock.arrow.circlepath")
                        .foregroundStyle(.orange)
                }
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)

            if let lastUpdated {
                Label(lastUpdated.formatted(date: .abbreviated, time: .shortened), systemImage: "arrow.clockwise")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if provenance == .ssrFallback {
                VStack(alignment: .leading, spacing: 4) {
                    Text("SSR fallback ativo")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.orange)
                    Text("Itens e archetypes por time podem estar ausentes porque o payload embutido nao estava disponivel.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.orange.opacity(0.12))
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 4)
    }
}
