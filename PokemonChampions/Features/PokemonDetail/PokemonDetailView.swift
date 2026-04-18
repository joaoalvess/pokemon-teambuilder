import SwiftUI

struct PokemonDetailView: View {
    @State private var screenModel: PokemonDetailScreenModel

    init(screenModel: PokemonDetailScreenModel) {
        _screenModel = State(initialValue: screenModel)
    }

    var body: some View {
        Group {
            if screenModel.state.isInitialLoading && !screenModel.state.hasContent {
                ProgressView("Carregando detalhe...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let error = screenModel.state.errorBanner, !screenModel.state.hasContent {
                ErrorStateView(error: error) {
                    Task { await screenModel.refresh() }
                }
            } else if let detail = screenModel.state.content {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        PokemonDetailHero(
                            detail: detail,
                            lastUpdated: screenModel.state.lastUpdated,
                            isStale: screenModel.state.isStale
                        )

                        if let error = screenModel.state.errorBanner {
                            InlineErrorBanner(error: error)
                        }

                        PokemonStatsSection(stats: detail.baseStats)
                        PokemonPercentSection(title: "Common Moves", entries: detail.commonMoves)
                        PokemonPercentSection(title: "Common Abilities", entries: detail.commonAbilities)
                        PokemonPercentSection(title: "Common Items", entries: detail.commonItems)
                        PokemonPercentSection(title: "Common Teammates", entries: detail.commonTeammates)
                        FeaturedTeamsSection(teams: detail.featuredTeams)

                        Link(destination: detail.webPageURL) {
                            Label("Abrir no Pikalytics", systemImage: "link")
                                .font(.subheadline.weight(.semibold))
                        }
                    }
                    .padding()
                }
                .refreshable {
                    await screenModel.refresh()
                }
            } else {
                EmptyStateView(
                    title: "Sem dados do Pokemon",
                    message: "Puxe para atualizar e tentar de novo.",
                    systemImage: "tray"
                )
            }
        }
        .navigationTitle(screenModel.state.content?.pokemonName ?? screenModel.slug.rawValue)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await screenModel.load()
        }
    }
}

private struct PokemonDetailHero: View {
    let detail: PokemonDetail
    let lastUpdated: Date?
    let isStale: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            PokemonSpriteView(
                spriteKey: SpriteKey(detail.slug.rawValue.lowercased().replacingOccurrences(of: "-", with: "_")),
                displayName: detail.pokemonName,
                size: 88
            )

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(detail.pokemonName)
                        .font(.title2.weight(.bold))
                    if isStale {
                        Label("Stale", systemImage: "clock.arrow.circlepath")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.orange)
                    }
                }

                Text(detail.formatLabel)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                HStack {
                    Label(detail.game, systemImage: "gamecontroller")
                    Label(detail.dataDate, systemImage: "calendar")
                }
                .font(.caption)
                .foregroundStyle(.secondary)

                if let lastUpdated {
                    Label(lastUpdated.formatted(date: .abbreviated, time: .shortened), systemImage: "arrow.clockwise")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

private struct PokemonStatsSection: View {
    let stats: [PokemonStat]

    private let columns = [
        GridItem(.adaptive(minimum: 88), spacing: 12)
    ]

    var body: some View {
        GroupBox("Base Stats") {
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(stats) { stat in
                    VStack(spacing: 4) {
                        Text(stat.label)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(stat.value.formatted())
                            .font(.headline.monospacedDigit())
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color.secondary.opacity(0.08))
                    )
                }
            }
        }
    }
}

private struct PokemonPercentSection: View {
    let title: String
    let entries: [PokemonPercentEntry]

    var body: some View {
        GroupBox(title) {
            VStack(spacing: 12) {
                ForEach(entries) { entry in
                    HStack {
                        Text(entry.name)
                            .font(.subheadline)
                        Spacer()
                        Text(entry.percent.formatted(.number.precision(.fractionLength(3))) + "%")
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct FeaturedTeamsSection: View {
    let teams: [FeaturedTeamSummary]

    var body: some View {
        GroupBox("Featured Teams") {
            VStack(alignment: .leading, spacing: 16) {
                ForEach(teams) { team in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Team \(team.teamNumber)")
                                .font(.headline)
                            Spacer()
                            Text(team.record)
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }

                        Text(team.author)
                            .font(.subheadline.weight(.semibold))

                        Text(team.pokemon.joined(separator: ", "))
                            .font(.footnote)
                            .foregroundStyle(.secondary)

                        HStack(spacing: 12) {
                            if let ability = team.ability {
                                Label(ability, systemImage: "sparkles")
                            }
                            if let item = team.item {
                                Label(item, systemImage: "shippingbox")
                            }
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)

                        if !team.moves.isEmpty {
                            Text(team.moves.joined(separator: " • "))
                                .font(.caption)
                        }

                        Text("Event: \(team.eventId)")
                            .font(.caption2.monospaced())
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 4)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
