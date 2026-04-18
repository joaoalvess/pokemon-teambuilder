import SwiftUI

struct PokedexView: View {
    @State private var screenModel: PokedexScreenModel

    init(screenModel: PokedexScreenModel) {
        _screenModel = State(initialValue: screenModel)
    }

    var body: some View {
        Group {
            if screenModel.state.isInitialLoading && !screenModel.state.hasContent {
                ProgressView("Carregando Pokedex...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let error = screenModel.state.errorBanner, !screenModel.state.hasContent {
                ErrorStateView(error: error) {
                    Task { await screenModel.refresh() }
                }
            } else if let snapshot = screenModel.state.content {
                List {
                    Section {
                        PokedexHeader(
                            snapshot: snapshot,
                            lastUpdated: screenModel.state.lastUpdated,
                            isStale: screenModel.state.isStale
                        )
                    }

                    if let error = screenModel.state.errorBanner {
                        Section {
                            InlineErrorBanner(error: error)
                        }
                    }

                    if screenModel.filteredEntries.isEmpty {
                        Section {
                            EmptyStateView(
                                title: "Nenhum Pokemon encontrado",
                                message: "Ajuste a busca para encontrar outro Pokemon do meta.",
                                systemImage: "magnifyingglass"
                            )
                        }
                    } else {
                        Section {
                            ForEach(screenModel.filteredEntries) { entry in
                                NavigationLink(value: entry.slug) {
                                    PokedexRow(entry: entry)
                                }
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .searchable(text: $screenModel.searchText, prompt: "Buscar Pokemon")
                .refreshable {
                    await screenModel.refresh()
                }
            } else {
                EmptyStateView(
                    title: "Sem dados da Pokedex",
                    message: "Puxe para atualizar e tentar de novo.",
                    systemImage: "tray"
                )
            }
        }
        .navigationTitle("Pokedex")
        .task {
            await screenModel.load()
        }
    }
}
