import SwiftUI

struct PokedexHeader: View {
    let snapshot: PokedexSnapshot
    let lastUpdated: Date?
    let isStale: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image("PokeballIcon")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 22, height: 22)
                Text(snapshot.formatLabel)
                    .font(.headline)
                Spacer()
                if isStale {
                    Label("Stale", systemImage: "clock.arrow.circlepath")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.orange)
                }
            }

            Text(snapshot.game)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            HStack {
                Label("Data \(snapshot.dataDate)", systemImage: "calendar")
                if let lastUpdated {
                    Label(lastUpdated.formatted(date: .abbreviated, time: .shortened), systemImage: "arrow.clockwise")
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 8)
    }
}
