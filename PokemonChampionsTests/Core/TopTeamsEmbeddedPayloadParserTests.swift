import Foundation
import Testing
@testable import PokemonChampions

@Suite("TopTeamsEmbeddedPayloadParser")
struct TopTeamsEmbeddedPayloadParserTests {
    private let extractor = TopTeamsPayloadExtractor()
    private let parser = TopTeamsEmbeddedPayloadParser()

    @Test("parse sorts teams by ranking and preserves sprite keys")
    func parsesFixture() throws {
        let html = try FixtureLoader.text(named: "topteams-embedded.html")
        let payload = try extractor.extract(from: html)

        let snapshot = try parser.parse(payload)

        #expect(snapshot.formatCode == "championstournaments")
        #expect(snapshot.teams.count == 2)
        #expect(snapshot.teams.first?.ranking == 1)
        #expect(snapshot.teams.first?.author == "Player One")
        #expect(snapshot.teams.last?.pokemon.first?.spriteKey == SpriteKey("pelipper"))
        #expect(snapshot.teams.last?.pokemon[1].item == nil)
    }

    @Test("invalid format fails validation")
    func invalidFormatFails() throws {
        let html = try FixtureLoader.text(named: "topteams-embedded.html")
        let payload = try extractor.extract(from: html)
        let badPayload = payload.replacingOccurrences(
            of: "\"championstournaments\"",
            with: "\"badformat\"",
            options: [],
            range: payload.range(of: "\"championstournaments\"")
        )

        #expect(throws: PikalyticsParseError.invalidValue("format=badformat")) {
            try parser.parse(badPayload)
        }
    }
}
