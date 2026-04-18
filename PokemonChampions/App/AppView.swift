import SwiftUI

struct AppView: View {
    @Environment(AppContainer.self) private var container
    @State private var selection: AppTab = .pokedex
    @State private var pokedexPath = NavigationPath()
    @State private var topTeamsPath = NavigationPath()

    var body: some View {
        TabView(selection: $selection) {
            NavigationStack(path: $pokedexPath) {
                PokedexView(
                    screenModel: PokedexScreenModel(
                        client: container.pikalyticsAIClient
                    )
                )
                .navigationDestination(for: PokemonSlug.self) { slug in
                    PokemonDetailView(
                        screenModel: PokemonDetailScreenModel(
                            slug: slug,
                            client: container.pikalyticsAIClient
                        )
                    )
                }
            }
            .tabItem {
                Label(AppTab.pokedex.title, systemImage: AppTab.pokedex.systemImage)
            }
            .tag(AppTab.pokedex)

            NavigationStack(path: $topTeamsPath) {
                TopTeamsView(
                    screenModel: TopTeamsScreenModel(
                        client: container.topTeamsClient
                    )
                )
            }
            .tabItem {
                Label(AppTab.topTeams.title, systemImage: AppTab.topTeams.systemImage)
            }
            .tag(AppTab.topTeams)
        }
    }
}
