import SwiftUI

struct TeamCard: View {
    let team: TopTeamPreview

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("#\(team.ranking)")
                        .font(.headline.monospacedDigit())
                    Text(team.record)
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                .frame(width: 72, alignment: .leading)

                VStack(alignment: .leading, spacing: 6) {
                    Text(team.author)
                        .font(.headline)

                    Text(team.tournamentLabel)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)

                    if !team.archetypes.isEmpty {
                        TeamArchetypeChips(archetypes: team.archetypes)
                    }
                }

                Spacer(minLength: 0)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(team.pokemon) { pokemon in
                        VStack(spacing: 6) {
                            PokemonSpriteView(
                                spriteKey: pokemon.spriteKey,
                                displayName: pokemon.name,
                                size: 44
                            )
                            Text(pokemon.name)
                                .font(.caption2)
                                .lineLimit(1)
                        }
                        .frame(width: 52)
                    }
                }
                .padding(.vertical, 2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 8)
    }
}

private struct TeamArchetypeChips: View {
    let archetypes: [String]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(archetypes, id: \.self) { archetype in
                    Text(TopTeamsArchetypeLabel.displayName(for: archetype))
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(
                            Capsule()
                                .fill(Color.secondary.opacity(0.12))
                        )
                }
            }
        }
    }
}
