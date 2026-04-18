import Foundation
import Testing
@testable import PokemonChampions

@Suite("TopTeamsSSRParser")
struct TopTeamsSSRParserTests {
    private let parser = TopTeamsSSRParser()

    @Test("parse SSR fallback extracts preview data")
    func parsesFixture() throws {
        let html = try FixtureLoader.text(named: "topteams-ssr.html")

        let snapshot = try parser.parse(html)

        #expect(snapshot.formatCode == "championstournaments")
        #expect(snapshot.teams.count == 2)
        #expect(snapshot.teams.first?.ranking == 1)
        #expect(snapshot.teams.first?.author == "SSR One")
        #expect(snapshot.teams.first?.archetypes == [])
        #expect(snapshot.teams.first?.pokemon.first?.item == nil)
        #expect(snapshot.teams.first?.pokemon.first?.spriteKey == SpriteKey("charizard_megay"))
        #expect(snapshot.teams.last?.wins == 9)
        #expect(snapshot.teams.last?.losses == 1)
        #expect(snapshot.teams.last?.ties == 0)
    }
}
