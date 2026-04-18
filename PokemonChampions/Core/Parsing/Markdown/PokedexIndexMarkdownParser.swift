import Foundation

nonisolated struct PokedexIndexMarkdownParser: Sendable {
    nonisolated func parse(_ markdown: String) throws -> PokedexSnapshot {
        let lines = MarkdownParserSupport.normalizedLines(markdown)
        let title = lines.first?.trimmingCharacters(in: .whitespaces) ?? ""
        guard title.hasPrefix("# ") else {
            throw PikalyticsParseError.malformedRow("missing title")
        }

        let formatInfoLines = try MarkdownParserSupport.sectionLines(afterHeading: "## Format Information", in: lines)
        let formatInfo = try parseFormatInformation(formatInfoLines)

        let tableLines = try MarkdownParserSupport.sectionLines(afterHeading: "## Top 50 Pokemon by Usage", in: lines)
        let trimmedTableLines = MarkdownParserSupport.trimmedNonEmptyLines(tableLines)
        guard trimmedTableLines.count >= 3 else {
            throw PikalyticsParseError.malformedTable("Top 50 Pokemon by Usage")
        }

        let expectedHeader = ["Rank", "Pokemon", "Usage %", "Web Page", "AI Data"]
        guard MarkdownParserSupport.parseTableRow(trimmedTableLines[0]) == expectedHeader else {
            throw PikalyticsParseError.malformedTable("Top 50 Pokemon by Usage")
        }

        let rows = try MarkdownParserSupport.markdownTableRows(
            named: "Top 50 Pokemon by Usage",
            from: trimmedTableLines
        )
        let items = try rows.map(parseRow)

        guard items.count == 50 else {
            throw PikalyticsParseError.unexpectedItemCount(
                label: "Top 50 Pokemon by Usage",
                expected: 50,
                actual: items.count
            )
        }

        return PokedexSnapshot(
            formatCode: formatInfo.formatCode,
            formatLabel: formatInfo.formatLabel,
            game: formatInfo.game,
            dataDate: formatInfo.dataDate,
            standardUIURL: formatInfo.standardUIURL,
            items: items
        )
    }

    private nonisolated func parseFormatInformation(_ lines: [String]) throws -> (
        formatCode: String,
        formatLabel: String,
        game: String,
        dataDate: String,
        standardUIURL: URL
    ) {
        var values: [String: String] = [:]
        for line in MarkdownParserSupport.trimmedNonEmptyLines(lines) where line.hasPrefix("- ") {
            let body = String(line.dropFirst(2))
            guard let separator = body.range(of: ": ") else {
                throw PikalyticsParseError.malformedRow(line)
            }
            let key = MarkdownParserSupport.stripMarkdown(String(body[..<separator.lowerBound]))
            let value = String(body[separator.upperBound...]).trimmingCharacters(in: .whitespaces)
            values[key] = value
        }

        guard
            let formatLabel = values["Format"],
            let formatCode = values["Format Code"],
            let game = values["Game"],
            let dataDate = values["Data Date"],
            let standardUIText = values["Standard UI"],
            let standardUIURL = MarkdownParserSupport.extractURL(from: standardUIText)
        else {
            throw PikalyticsParseError.missingField("Format Information")
        }

        return (
            formatCode: MarkdownParserSupport.stripMarkdown(formatCode),
            formatLabel: MarkdownParserSupport.stripMarkdown(formatLabel),
            game: MarkdownParserSupport.stripMarkdown(game),
            dataDate: MarkdownParserSupport.stripMarkdown(dataDate),
            standardUIURL: standardUIURL
        )
    }

    private nonisolated func parseRow(_ row: [String]) throws -> PokedexEntry {
        guard row.count == 5 else {
            throw PikalyticsParseError.malformedRow(row.joined(separator: " | "))
        }

        guard let rank = Int(row[0]) else {
            throw PikalyticsParseError.invalidValue("rank=\(row[0])")
        }

        let pokemonName = MarkdownParserSupport.stripMarkdown(row[1])
        let usageText = row[2].replacingOccurrences(of: "%", with: "")
        guard let usagePercent = Double(usageText) else {
            throw PikalyticsParseError.invalidValue("usage=\(row[2])")
        }

        guard
            let webPageURL = MarkdownParserSupport.extractURL(from: row[3]),
            let aiDataURL = MarkdownParserSupport.extractURL(from: row[4])
        else {
            throw PikalyticsParseError.missingField("item URLs")
        }

        let slug = PokemonSlug(aiDataURL.lastPathComponent)
        return PokedexEntry(
            rank: rank,
            pokemonName: pokemonName,
            usagePercent: usagePercent,
            webPageURL: webPageURL,
            aiDataURL: aiDataURL,
            slug: slug
        )
    }
}
