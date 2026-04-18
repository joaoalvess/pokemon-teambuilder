import Foundation
import Testing
@testable import PokemonChampions

@Suite("PokemonSlug")
struct PokemonSlugTests {
    @Test("preserva formas observadas do Pikalytics", arguments: [
        "Incineroar",
        "Rotom-Wash",
        "Ninetales-Alola",
        "Typhlosion-Hisui",
        "Urshifu-Rapid-Strike"
    ])
    func preservesRawValue(raw: String) {
        let slug = PokemonSlug(raw)
        #expect(slug.rawValue == raw)
        #expect(slug.description == raw)
    }

    @Test("serializa como string plana, não objeto")
    func encodesAsPlainString() throws {
        let slug = PokemonSlug("Ninetales-Alola")
        let data = try JSONEncoder().encode(slug)
        let json = String(data: data, encoding: .utf8)
        #expect(json == "\"Ninetales-Alola\"")
    }

    @Test("round-trip Codable")
    func roundTrips() throws {
        let original = PokemonSlug("Urshifu-Rapid-Strike")
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(PokemonSlug.self, from: data)
        #expect(decoded == original)
    }

    @Test("dois slugs com mesmo raw são iguais e têm mesmo hash")
    func equalityAndHash() {
        let a = PokemonSlug("Incineroar")
        let b = PokemonSlug("Incineroar")
        let c = PokemonSlug("Sneasler")
        #expect(a == b)
        #expect(a.hashValue == b.hashValue)
        #expect(a != c)
    }
}
