import SwiftUI

struct PokemonSpriteView: View {
    let spriteKey: SpriteKey?
    let displayName: String
    let size: CGFloat

    @State private var source: Source = .preferred

    init(spriteKey: SpriteKey?, displayName: String, size: CGFloat = 56) {
        self.spriteKey = spriteKey
        self.displayName = displayName
        self.size = size
    }

    var body: some View {
        AsyncPhaseView(url: activeURL) { image in
            image
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
        } placeholder: {
            placeholder
        } failure: {
            if spriteKey != nil, source == .preferred {
                FallbackAttemptView(placeholder: placeholder) {
                    source = .fallback
                }
            } else {
                placeholder
            }
        }
        .frame(width: size, height: size)
        .accessibilityLabel(Text(displayName))
        .onChange(of: spriteKey?.rawValue) { _, _ in
            source = .preferred
        }
    }

    private var activeURL: URL? {
        guard let spriteKey else { return nil }

        switch source {
        case .preferred:
            return Endpoint.sprite(spriteKey).url
        case .fallback:
            return URL(string: "https://www.pikalytics.com/images/championssprites/\(spriteKey.rawValue).png")
        }
    }

    private var placeholder: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.secondary.opacity(0.12))

            Text(String(displayName.prefix(1)).uppercased())
                .font(.headline.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .frame(width: size, height: size)
    }

    private enum Source {
        case preferred
        case fallback
    }
}

private struct FallbackAttemptView<Placeholder: View>: View {
    let placeholder: Placeholder
    let onAppear: @MainActor () -> Void

    var body: some View {
        placeholder
            .task {
                onAppear()
            }
    }
}
