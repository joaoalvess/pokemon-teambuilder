import Foundation
import Testing
@testable import PokemonChampions

@Suite("PokemonDetailMarkdownParser")
struct PokemonDetailMarkdownParserTests {
    private let parser = PokemonDetailMarkdownParser()

    @Test("happy path parseia quick info, listas, featured teams e base stats")
    func parsesFixture() throws {
        let markdown = try FixtureLoader.text(named: "pikalytics-ai-pokedex-incineroar.md")
        let detail = try parser.parse(markdown)

        #expect(detail.slug == PokemonSlug("Incineroar"))
        #expect(detail.pokemonName == "Incineroar")
        #expect(detail.commonMoves.count == 10)
        #expect(detail.commonAbilities.count == 3)
        #expect(detail.commonItems.count == 10)
        #expect(detail.commonTeammates.count == 6)
        #expect(detail.featuredTeams.count == 10)
        #expect(detail.baseStats.first { $0.label == "BST" }?.value == 530)
    }

    @Test("falha sem Quick Info")
    func failsWithoutQuickInfo() throws {
        let markdown = try FixtureLoader.text(named: "pikalytics-ai-pokedex-incineroar.md")
            .replacingOccurrences(of: "## Quick Info", with: "## Missing Info")

        #expect(throws: PikalyticsParseError.missingSection("## Quick Info")) {
            try parser.parse(markdown)
        }
    }

    @Test("falha sem uma secao Common obrigatoria")
    func failsWithoutCommonItemsSection() throws {
        let markdown = try FixtureLoader.text(named: "pikalytics-ai-pokedex-incineroar.md")
            .replacingOccurrences(of: "## Common Items", with: "## Items")

        #expect(throws: PikalyticsParseError.missingSection("## Common Items")) {
            try parser.parse(markdown)
        }
    }

    @Test("falha com bloco featured team malformado")
    func failsOnMalformedFeaturedTeamBlock() throws {
        let markdown = try FixtureLoader.text(named: "pikalytics-ai-pokedex-incineroar.md")
            .replacingOccurrences(of: "*Event: 69c721f436f5b5c303dbf53c*", with: "*Evento quebrado*")

        #expect(throws: PikalyticsParseError.missingField("Featured Team block")) {
            try parser.parse(markdown)
        }
    }

    @Test("falha sem tabela de base stats")
    func failsWithoutBaseStatsTable() throws {
        let markdown = try FixtureLoader.text(named: "pikalytics-ai-pokedex-incineroar.md")
            .replacingOccurrences(of: "| Stat | Value |", with: "Stat | Value |")

        #expect(throws: PikalyticsParseError.self) {
            try parser.parse(markdown)
        }
    }
}
