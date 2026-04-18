import Foundation
import SwiftSoup

nonisolated struct TopTeamsSSRParser: Sendable {
    nonisolated func parse(_ html: String) throws -> TopTeamsSnapshot {
        let document = try SwiftSoup.parse(html)
        let teamNodes = try document.select(".aggregated-team-entry.topteams-team-entry")

        guard !teamNodes.isEmpty() else {
            throw PikalyticsParseError.missingSection(".aggregated-team-entry.topteams-team-entry")
        }

        let heroTitle = try document.select("h1").first()?.text() ?? PikalyticsFormat.label
        let formatLabel = heroTitle.hasSuffix(" Top Teams")
            ? String(heroTitle.dropLast(" Top Teams".count))
            : heroTitle

        let teams = try teamNodes.array().enumerated().map { index, element in
            let rankingText = try element.select(".topteams-rank-pill").first()?.text() ?? ""
            let ranking = try parseRanking(rankingText)

            let record = try element.select(".topteams-record-badge").first()?.text()
                .trimmingCharacters(in: .whitespacesAndNewlines)
                ?? ""
            let recordData = try parseRecord(record)

            let author = try element.select(".team-author-info").first()?.text()
                .trimmingCharacters(in: .whitespacesAndNewlines)
                ?? ""
            guard !author.isEmpty else {
                throw PikalyticsParseError.missingField("team author")
            }

            let tournamentLabel = try element.select(".topteams-event-name").first()?.text()
                .trimmingCharacters(in: .whitespacesAndNewlines)
                ?? ""
            guard !tournamentLabel.isEmpty else {
                throw PikalyticsParseError.missingField("tournament label")
            }

            guard
                let sourceURLString = try element.select(".topteams-source-link").first()?.attr("href"),
                let sourceURL = URL(string: sourceURLString),
                !sourceURLString.isEmpty
            else {
                throw PikalyticsParseError.missingField("source link")
            }

            let authorId = try element.attr("data-author-id").trimmingCharacters(in: .whitespacesAndNewlines)
            let tournamentId = try element.attr("data-tournament-id").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !authorId.isEmpty else {
                throw PikalyticsParseError.missingField("data-author-id")
            }
            guard !tournamentId.isEmpty else {
                throw PikalyticsParseError.missingField("data-tournament-id")
            }

            let classes = try element.classNames()
            let spotlightClass = classes.first(where: { $0.hasPrefix("is-spotlight-") }) ?? ""

            let pokemon = try element.select(".topteams-pokemon-collage-image").array().map(parsePokemon)
            guard !pokemon.isEmpty else {
                throw PikalyticsParseError.missingField("team pokemon")
            }

            return TopTeamPreview(
                ranking: ranking,
                author: author,
                authorId: authorId,
                record: record,
                wins: recordData.wins,
                losses: recordData.losses,
                ties: recordData.ties,
                tournamentId: tournamentId,
                tournamentLabel: tournamentLabel,
                fullIndex: index,
                sourceURL: sourceURL,
                spotlightClass: spotlightClass,
                archetypes: [],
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
            formatCode: PikalyticsFormat.slug,
            formatLabel: formatLabel,
            sourceURL: Endpoint.topTeamsHTML.url,
            teams: teams
        )
    }

    private nonisolated func parseRanking(_ text: String) throws -> Int {
        let normalized = text.replacingOccurrences(of: "#", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let ranking = Int(normalized) else {
            throw PikalyticsParseError.invalidValue("ranking=\(text)")
        }
        return ranking
    }

    private nonisolated func parseRecord(_ text: String) throws -> (wins: Int, losses: Int, ties: Int) {
        let numbers = text
            .components(separatedBy: CharacterSet.decimalDigits.inverted)
            .compactMap { Int($0) }

        guard numbers.count == 3 else {
            throw PikalyticsParseError.invalidValue("record=\(text)")
        }

        return (numbers[0], numbers[1], numbers[2])
    }

    private nonisolated func parsePokemon(_ element: Element) throws -> TopTeamPreviewPokemon {
        let name = try element.attr("alt").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            throw PikalyticsParseError.missingField("pokemon alt")
        }

        let source = try element.attr("src").trimmingCharacters(in: .whitespacesAndNewlines)
        let spriteKey = spriteKeyFromImageSource(source)

        return TopTeamPreviewPokemon(
            name: name,
            item: nil,
            spriteKey: spriteKey
        )
    }

    private nonisolated func spriteKeyFromImageSource(_ source: String) -> SpriteKey? {
        guard !source.isEmpty else { return nil }
        let lastPath = source.split(separator: "/").last.map(String.init) ?? source
        let rawValue = lastPath.replacingOccurrences(of: ".png", with: "")
        guard !rawValue.isEmpty else { return nil }
        return SpriteKey(rawValue)
    }
}
