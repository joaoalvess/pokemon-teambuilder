import Foundation
import Testing
@testable import PokemonChampions

@Suite("PokedexIndexMarkdownParser")
struct PokedexIndexMarkdownParserTests {
    private let parser = PokedexIndexMarkdownParser()

    @Test("happy path parseia top 50 e preserva slugs")
    func parsesFixture() throws {
        let markdown = try FixtureLoader.text(named: "pikalytics-ai-pokedex-index.md")
        let snapshot = try parser.parse(markdown)

        #expect(snapshot.formatCode == "championstournaments")
        #expect(snapshot.items.count == 50)
        #expect(snapshot.items.first?.pokemonName == "Incineroar")
        #expect(snapshot.items.first?.slug == PokemonSlug("Incineroar"))
        #expect(snapshot.items.first { $0.pokemonName == "Rotom-Wash" }?.slug == PokemonSlug("Rotom-Wash"))
        #expect(snapshot.items.first { $0.pokemonName == "Ninetales-Alola" }?.slug == PokemonSlug("Ninetales-Alola"))
        #expect(snapshot.items.first { $0.pokemonName == "Typhlosion-Hisui" }?.slug == PokemonSlug("Typhlosion-Hisui"))
    }

    @Test("falha sem Format Information")
    func failsWithoutFormatInformation() throws {
        let markdown = try FixtureLoader.text(named: "pikalytics-ai-pokedex-index.md")
            .replacingOccurrences(of: "## Format Information", with: "## Missing Information")

        #expect(throws: PikalyticsParseError.missingSection("## Format Information")) {
            try parser.parse(markdown)
        }
    }

    @Test("falha sem tabela top 50")
    func failsWithoutTopTable() throws {
        let markdown = try FixtureLoader.text(named: "pikalytics-ai-pokedex-index.md")
            .replacingOccurrences(of: "## Top 50 Pokemon by Usage", with: "## Top Pokemon")

        #expect(throws: PikalyticsParseError.missingSection("## Top 50 Pokemon by Usage")) {
            try parser.parse(markdown)
        }
    }

    @Test("falha com linha malformada")
    func failsOnMalformedRow() throws {
        let markdown = try FixtureLoader.text(named: "pikalytics-ai-pokedex-index.md")
            .replacingOccurrences(
                of: "| 1 | **Incineroar** | 53.99% | [View](https://www.pikalytics.com/pokedex/championstournaments/Incineroar) | [AI](https://www.pikalytics.com/ai/pokedex/championstournaments/Incineroar) |",
                with: "| 1 | **Incineroar** | 53.99% |"
            )

        #expect(throws: PikalyticsParseError.self) {
            try parser.parse(markdown)
        }
    }

    @Test("falha com usage invalido")
    func failsOnInvalidPercent() throws {
        let markdown = try FixtureLoader.text(named: "pikalytics-ai-pokedex-index.md")
            .replacingOccurrences(of: "53.99%", with: "oops%")

        #expect(throws: PikalyticsParseError.invalidValue("usage=oops%")) {
            try parser.parse(markdown)
        }
    }
}
