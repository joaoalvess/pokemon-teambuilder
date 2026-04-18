import Foundation

nonisolated struct TopTeamsEmbeddedPayloadParser: Sendable {
    private let decoder = JSONDecoder()

    nonisolated func parse(_ payload: String) throws -> TopTeamsSnapshot {
        let decoded: RootPayload
        do {
            decoded = try decoder.decode(RootPayload.self, from: Data(payload.utf8))
        } catch {
            throw PikalyticsParseError.invalidValue("topteams embedded payload json")
        }

        guard decoded.format == PikalyticsFormat.slug else {
            throw PikalyticsParseError.invalidValue("format=\(decoded.format)")
        }
        guard !decoded.formatLabel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw PikalyticsParseError.missingField("formatLabel")
        }
        guard !decoded.teams.isEmpty else {
            throw PikalyticsParseError.missingField("teams")
        }

        let teams = try decoded.teams.map { team in
            let tournamentLabel = team.tournamentLabel?.trimmingCharacters(in: .whitespacesAndNewlines)
            let resolvedTournamentLabel = tournamentLabel?.isEmpty == false
                ? tournamentLabel!
                : (decoded.tournamentLabels[team.tournamentId] ?? "")

            guard !resolvedTournamentLabel.isEmpty else {
                throw PikalyticsParseError.missingField("tournamentLabel")
            }

            let sourceURL = try parseURL(team.link, label: "link")
            let pokemon = team.pokemon.map {
                TopTeamPreviewPokemon(
                    name: $0.name,
                    item: $0.item,
                    spriteKey: $0.championsSpriteKey.map(SpriteKey.init)
                )
            }

            return TopTeamPreview(
                ranking: team.ranking,
                author: team.author,
                authorId: team.authorId,
                record: team.record,
                wins: team.recordData.wins,
                losses: team.recordData.losses,
                ties: team.recordData.ties,
                tournamentId: team.tournamentId,
                tournamentLabel: resolvedTournamentLabel,
                fullIndex: team.fullIndex,
                sourceURL: sourceURL,
                spotlightClass: team.spotlightClass,
                archetypes: team.archetypes,
                pokemon: pokemon
            )
        }
        .sorted { lhs, rhs in
            if lhs.ranking == rhs.ranking {
                return lhs.fullIndex < rhs.fullIndex
            }
            return lhs.ranking < rhs.ranking
        }

        return TopTeamsSnapshot(
            formatCode: decoded.format,
            formatLabel: decoded.formatLabel,
            sourceURL: Endpoint.topTeamsHTML.url,
            teams: teams
        )
    }

    private nonisolated func parseURL(_ rawValue: String, label: String) throws -> URL {
        guard let url = URL(string: rawValue) else {
            throw PikalyticsParseError.invalidValue("\(label)=\(rawValue)")
        }
        return url
    }
}

private nonisolated extension TopTeamsEmbeddedPayloadParser {
    struct RootPayload: Decodable {
        let format: String
        let formatLabel: String
        let teams: [TeamPayload]
        let tournamentLabels: [String: String]
    }

    struct TeamPayload: Decodable {
        let archetypes: [String]
        let author: String
        let authorId: String
        let fullIndex: Int
        let link: String
        let pokemon: [PokemonPayload]
        let ranking: Int
        let spotlightClass: String
        let record: String
        let recordData: RecordDataPayload
        let tournamentId: String
        let tournamentLabel: String?
    }

    struct PokemonPayload: Decodable {
        let championsSpriteKey: String?
        let item: String?
        let name: String
    }

    struct RecordDataPayload: Decodable {
        let wins: Int
        let losses: Int
        let ties: Int
    }
}
