import SwiftUI

@main
struct PokemonChampionsApp: App {
    @State private var container = AppContainer()

    var body: some Scene {
        WindowGroup {
            AppView()
                .environment(container)
        }
    }
}
