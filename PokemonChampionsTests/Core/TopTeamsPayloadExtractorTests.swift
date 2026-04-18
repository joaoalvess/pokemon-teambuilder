import Foundation
import Testing
@testable import PokemonChampions

@Suite("TopTeamsPayloadExtractor")
struct TopTeamsPayloadExtractorTests {
    private let extractor = TopTeamsPayloadExtractor()

    @Test("extract happy path from fixture")
    func extractsPayloadFromFixture() throws {
        let html = try FixtureLoader.text(named: "topteams-embedded.html")

        let payload = try extractor.extract(from: html)

        #expect(payload.contains("\"format\": \"championstournaments\""))
        #expect(payload.contains("\"tournamentLabels\""))
    }

    @Test("brace matching respects braces inside strings")
    func braceMatchingRespectsStrings() throws {
        let html = """
        <script>
        window.__TOPTEAMS_DATA__ = {"format":"championstournaments","formatLabel":"Pokemon Champions VGC 2026 Tournament","teams":[{"author":"Brace Tester","authorId":"brace","fullIndex":0,"link":"https://example.com","pokemon":[{"championsSpriteKey":"pelipper","item":"Focus Sash","name":"Pelipper"}],"ranking":1,"spotlightClass":"is-spotlight-gold","record":"1 - 0 - 0","recordData":{"wins":1,"losses":0,"ties":0},"tournamentId":"tour","tournamentLabel":"Cup {A} with \\"quotes\\"","archetypes":[]}],"tournamentLabels":{"tour":"Cup {A}"}};</script>
        """

        let payload = try extractor.extract(from: html)

        #expect(payload.contains("Cup {A} with"))
        #expect(payload.hasPrefix("{"))
        #expect(payload.hasSuffix("}"))
    }

    @Test("unbalanced assignment fails")
    func unbalancedAssignmentFails() throws {
        let html = try FixtureLoader.text(named: "topteams-assignment-malformed.html")

        #expect(throws: PikalyticsParseError.invalidValue("unbalanced topteams payload")) {
            try extractor.extract(from: html)
        }
    }
}
