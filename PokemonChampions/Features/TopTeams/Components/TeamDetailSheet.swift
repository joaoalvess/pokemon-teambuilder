import SwiftUI

struct TeamDetailSheet: View {
    let team: TopTeamPreview
    let provenance: SnapshotProvenance?

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("#\(team.ranking)")
                                .font(.title3.weight(.bold))
                            Spacer()
                            Text(team.record)
                                .font(.headline.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }

                        Text(team.author)
                            .font(.title2.weight(.bold))

                        Text(team.tournamentLabel)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        if provenance == .ssrFallback {
                            Text("SSR fallback ativo: itens e archetypes por time podem estar incompletos.")
                                .font(.footnote)
                                .foregroundStyle(.orange)
                        } else if !team.archetypes.isEmpty {
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 8)], spacing: 8) {
                                ForEach(team.archetypes, id: \.self) { archetype in
                                    Text(TopTeamsArchetypeLabel.displayName(for: archetype))
                                        .font(.caption.weight(.semibold))
                                        .frame(maxWidth: .infinity)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 8)
                                        .background(
                                            RoundedRectangle(cornerRadius: 12)
                                                .fill(Color.secondary.opacity(0.12))
                                        )
                                }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Pokemon")
                            .font(.headline)

                        ForEach(team.pokemon) { pokemon in
                            HStack(spacing: 12) {
                                PokemonSpriteView(
                                    spriteKey: pokemon.spriteKey,
                                    displayName: pokemon.name,
                                    size: 52
                                )

                                VStack(alignment: .leading, spacing: 4) {
                                    Text(pokemon.name)
                                        .font(.subheadline.weight(.semibold))
                                    if let item = pokemon.item {
                                        Label(item, systemImage: "shippingbox")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }

                                Spacer()
                            }
                        }
                    }

                    Link(destination: team.sourceURL) {
                        Label("Abrir source no Limitless", systemImage: "link")
                            .font(.subheadline.weight(.semibold))
                    }
                }
                .padding()
            }
            .navigationTitle("Detalhe do Time")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fechar") {
                        dismiss()
                    }
                }
            }
        }
    }
}
