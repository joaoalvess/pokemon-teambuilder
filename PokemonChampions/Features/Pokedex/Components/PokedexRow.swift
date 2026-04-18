import SwiftUI

struct PokedexRow: View {
    let entry: PokedexEntry

    var body: some View {
        HStack(spacing: 12) {
            Text("#\(entry.rank)")
                .font(.headline.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 44, alignment: .leading)

            PokemonSpriteView(
                spriteKey: spriteKey,
                displayName: entry.pokemonName,
                size: 48
            )

            VStack(alignment: .leading, spacing: 4) {
                Text(entry.pokemonName)
                    .font(.headline)

                Text(entry.slug.rawValue)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 12)

            UsageBadge(usagePercent: entry.usagePercent)
        }
        .padding(.vertical, 4)
    }

    private var spriteKey: SpriteKey {
        // Best-effort UI mapping for the Pokedex routes, which expose slug but not spriteKey.
        SpriteKey(entry.slug.rawValue.lowercased().replacingOccurrences(of: "-", with: "_"))
    }
}
