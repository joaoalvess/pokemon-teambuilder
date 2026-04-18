import SwiftUI

struct TopTeamsFilterBar: View {
    let archetypes: [String]
    let selectedArchetype: String?
    let onSelectArchetype: (String?) -> Void

    var body: some View {
        if !archetypes.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    FilterChip(
                        title: "Todos",
                        isSelected: selectedArchetype == nil
                    ) {
                        onSelectArchetype(nil)
                    }

                    ForEach(archetypes, id: \.self) { archetype in
                        FilterChip(
                            title: TopTeamsArchetypeLabel.displayName(for: archetype),
                            isSelected: selectedArchetype == archetype
                        ) {
                            onSelectArchetype(selectedArchetype == archetype ? nil : archetype)
                        }
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }
}

private struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    Capsule()
                        .fill(isSelected ? Color.accentColor.opacity(0.18) : Color.secondary.opacity(0.12))
                )
                .overlay {
                    Capsule()
                        .stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 1)
                }
        }
        .buttonStyle(.plain)
    }
}
