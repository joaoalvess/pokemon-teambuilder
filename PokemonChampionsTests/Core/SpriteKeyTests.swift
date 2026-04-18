import Foundation
import Testing
@testable import PokemonChampions

@Suite("SpriteKey")
struct SpriteKeyTests {
    @Test("preserva underscores e formas especiais", arguments: [
        "incineroar",
        "rotom_heat",
        "froslass_mega",
        "basculegion",
        "kingambit"
    ])
    func preservesRawValue(raw: String) {
        let key = SpriteKey(raw)
        #expect(key.rawValue == raw)
    }

    @Test("serializa como string plana")
    func encodesAsPlainString() throws {
        let key = SpriteKey("rotom_heat")
        let data = try JSONEncoder().encode(key)
        let json = String(data: data, encoding: .utf8)
        #expect(json == "\"rotom_heat\"")
    }

    @Test("round-trip Codable")
    func roundTrips() throws {
        let original = SpriteKey("froslass_mega")
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(SpriteKey.self, from: data)
        #expect(decoded == original)
    }
}
