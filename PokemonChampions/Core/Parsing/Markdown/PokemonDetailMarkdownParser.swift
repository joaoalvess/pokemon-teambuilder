import Foundation

nonisolated struct PokemonDetailMarkdownParser: Sendable {
    nonisolated func parse(_ markdown: String) throws -> PokemonDetail {
        let lines = MarkdownParserSupport.normalizedLines(markdown)

        guard let titleLine = lines.first?.trimmingCharacters(in: .whitespaces),
              titleLine.hasPrefix("# "),
              let separator = titleLine.dropFirst(2).range(of: " - ")
        else {
            throw PikalyticsParseError.malformedRow("missing detail title")
        }

        let pokemonName = String(titleLine.dropFirst(2)[..<separator.lowerBound])
        let quickInfo = try parseQuickInfo(from: lines)
        let pageLinks = try parsePageLinks(from: lines)
        let commonMoves = try parsePercentEntries(sectionHeading: "## Common Moves", in: lines)
        let commonAbilities = try parsePercentEntries(sectionHeading: "## Common Abilities", in: lines)
        let commonItems = try parsePercentEntries(sectionHeading: "## Common Items", in: lines)
        let commonTeammates = try parsePercentEntries(sectionHeading: "## Common Teammates", in: lines)
        let featuredTeams = try parseFeaturedTeams(from: lines)
        let baseStats = try parseBaseStats(from: lines)

        return PokemonDetail(
            slug: PokemonSlug(pageLinks.aiDataURL.lastPathComponent),
            pokemonName: pokemonName,
            formatCode: quickInfo.formatCode,
            formatLabel: quickInfo.formatLabel,
            game: quickInfo.game,
            dataDate: quickInfo.dataDate,
            webPageURL: pageLinks.webPageURL,
            aiDataURL: pageLinks.aiDataURL,
            commonMoves: commonMoves,
            commonAbilities: commonAbilities,
            commonItems: commonItems,
            commonTeammates: commonTeammates,
            featuredTeams: featuredTeams,
            baseStats: baseStats
        )
    }

    private nonisolated func parseQuickInfo(from lines: [String]) throws -> (
        formatCode: String,
        formatLabel: String,
        game: String,
        dataDate: String
    ) {
        let quickInfoLines = try MarkdownParserSupport.sectionLines(afterHeading: "## Quick Info", in: lines)
        let rows = try MarkdownParserSupport.markdownTableRows(named: "Quick Info", from: quickInfoLines)

        var values: [String: String] = [:]
        for row in rows {
            guard row.count == 2 else {
                throw PikalyticsParseError.malformedRow(row.joined(separator: " | "))
            }
            values[MarkdownParserSupport.stripMarkdown(row[0])] = MarkdownParserSupport.stripMarkdown(row[1])
        }

        guard
            let formatText = values["Format"],
            let game = values["Game"],
            let dataDate = values["Data Date"]
        else {
            throw PikalyticsParseError.missingField("Quick Info")
        }

        let formatParts = formatText.components(separatedBy: " (")
        guard formatParts.count == 2 else {
            throw PikalyticsParseError.invalidValue("Format=\(formatText)")
        }

        return (
            formatCode: formatParts[1].replacingOccurrences(of: ")", with: ""),
            formatLabel: formatParts[0],
            game: game,
            dataDate: dataDate
        )
    }

    private nonisolated func parsePageLinks(from lines: [String]) throws -> (webPageURL: URL, aiDataURL: URL) {
        let pageLinkLines = try MarkdownParserSupport.sectionLines(afterHeading: "## Page Links", in: lines)
        let trimmedLines = MarkdownParserSupport.trimmedNonEmptyLines(pageLinkLines)

        var webPageURL: URL?
        var aiDataURL: URL?

        for line in trimmedLines where line.hasPrefix("- ") {
            let body = String(line.dropFirst(2))
            guard let separator = body.range(of: ": ") else {
                throw PikalyticsParseError.malformedRow(line)
            }
            let key = MarkdownParserSupport.stripMarkdown(String(body[..<separator.lowerBound]))
            let value = String(body[separator.upperBound...])

            switch key {
            case "Standard Web Page (for users)":
                webPageURL = MarkdownParserSupport.extractURL(from: value)
            case "AI Data (this page)":
                aiDataURL = MarkdownParserSupport.extractURL(from: value)
            default:
                continue
            }
        }

        guard let webPageURL, let aiDataURL else {
            throw PikalyticsParseError.missingField("Page Links")
        }
        return (webPageURL, aiDataURL)
    }

    private nonisolated func parsePercentEntries(sectionHeading: String, in lines: [String]) throws -> [PokemonPercentEntry] {
        let sectionLines = try MarkdownParserSupport.sectionLines(afterHeading: sectionHeading, in: lines)
        let entries = try MarkdownParserSupport.trimmedNonEmptyLines(sectionLines)
            .filter { $0.hasPrefix("- ") }
            .map(parsePercentLine)

        guard !entries.isEmpty else {
            throw PikalyticsParseError.missingSection(sectionHeading)
        }

        return entries
    }

    private nonisolated func parsePercentLine(_ line: String) throws -> PokemonPercentEntry {
        let body = String(line.dropFirst(2))
        guard let separator = body.range(of: ": ") else {
            throw PikalyticsParseError.malformedRow(line)
        }

        let name = MarkdownParserSupport.stripMarkdown(String(body[..<separator.lowerBound]))
        let percentText = String(body[separator.upperBound...]).replacingOccurrences(of: "%", with: "")
        guard let percent = Double(percentText) else {
            throw PikalyticsParseError.invalidValue("percent=\(body)")
        }

        return PokemonPercentEntry(name: name, percent: percent)
    }

    private nonisolated func parseFeaturedTeams(from lines: [String]) throws -> [FeaturedTeamSummary] {
        guard let sectionIndex = lines.firstIndex(where: { $0.trimmingCharacters(in: .whitespaces).hasPrefix("## Featured Teams with ") }) else {
            throw PikalyticsParseError.missingSection("## Featured Teams")
        }

        var sectionLines: [String] = []
        for line in lines[(sectionIndex + 1)...] {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("## ") {
                break
            }
            sectionLines.append(line)
        }

        let trimmedSectionLines = sectionLines.map { $0.trimmingCharacters(in: .whitespaces) }
        let teamIndexes = trimmedSectionLines.enumerated().compactMap { index, line in
            line.hasPrefix("### Team ") ? index : nil
        }

        guard !teamIndexes.isEmpty else {
            throw PikalyticsParseError.missingSection("Featured Teams")
        }

        return try teamIndexes.enumerated().map { offset, startIndex in
            let endIndex = offset + 1 < teamIndexes.count ? teamIndexes[offset + 1] : trimmedSectionLines.count
            let block = Array(trimmedSectionLines[startIndex..<endIndex]).filter { !$0.isEmpty }
            return try parseFeaturedTeamBlock(block)
        }
    }

    private nonisolated func parseFeaturedTeamBlock(_ lines: [String]) throws -> FeaturedTeamSummary {
        guard let header = lines.first else {
            throw PikalyticsParseError.malformedRow("empty featured team block")
        }

        let headerBody = header.replacingOccurrences(of: "### Team ", with: "")
        let headerPieces = headerBody.components(separatedBy: " by ")
        guard headerPieces.count == 2, let teamNumber = Int(headerPieces[0]) else {
            throw PikalyticsParseError.malformedRow(header)
        }

        var record: String?
        var eventID: String?
        var pokemon: [String]?
        var featuredSetPokemon: String?
        var ability: String?
        var item: String?
        var moves: [String] = []

        for line in lines.dropFirst() {
            if line.hasPrefix("*Record: ") {
                record = line
                    .replacingOccurrences(of: "*Record: ", with: "")
                    .replacingOccurrences(of: "*", with: "")
                    .trimmingCharacters(in: .whitespaces)
            } else if line.hasPrefix("*Event: ") {
                eventID = line
                    .replacingOccurrences(of: "*Event: ", with: "")
                    .replacingOccurrences(of: "*", with: "")
                    .trimmingCharacters(in: .whitespaces)
            } else if line.hasPrefix("**Pokemon**: ") {
                let value = line.replacingOccurrences(of: "**Pokemon**: ", with: "")
                pokemon = value
                    .split(separator: ",")
                    .map { $0.trimmingCharacters(in: .whitespaces) }
            } else if line.hasPrefix("**"), line.hasSuffix(" Set**:") {
                featuredSetPokemon = line
                    .replacingOccurrences(of: "**", with: "")
                    .replacingOccurrences(of: " Set:", with: "")
            } else if line.hasPrefix("- **Ability**: ") {
                ability = line.replacingOccurrences(of: "- **Ability**: ", with: "")
            } else if line.hasPrefix("- **Item**: ") {
                item = line.replacingOccurrences(of: "- **Item**: ", with: "")
            } else if line.hasPrefix("- **Moves**: ") {
                moves = line
                    .replacingOccurrences(of: "- **Moves**: ", with: "")
                    .split(separator: ",")
                    .map { $0.trimmingCharacters(in: .whitespaces) }
            }
        }

        guard let record, let eventID, let pokemon, let featuredSetPokemon else {
            throw PikalyticsParseError.missingField("Featured Team block")
        }

        return FeaturedTeamSummary(
            teamNumber: teamNumber,
            author: headerPieces[1],
            record: record,
            eventId: eventID,
            pokemon: pokemon,
            featuredSetPokemon: featuredSetPokemon,
            ability: ability,
            item: item,
            moves: moves
        )
    }

    private nonisolated func parseBaseStats(from lines: [String]) throws -> [PokemonStat] {
        guard let headingIndex = lines.firstIndex(where: { $0.trimmingCharacters(in: .whitespaces).hasPrefix("### What are the base stats for ") }) else {
            throw PikalyticsParseError.missingSection("Base Stats FAQ")
        }

        var tableLines: [String] = []
        for line in lines[(headingIndex + 1)...] {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("|") {
                tableLines.append(trimmed)
            } else if !tableLines.isEmpty {
                break
            }
        }

        let trimmedTableLines = MarkdownParserSupport.trimmedNonEmptyLines(tableLines)
        guard trimmedTableLines.count >= 3 else {
            throw PikalyticsParseError.malformedTable("Base Stats")
        }
        guard MarkdownParserSupport.parseTableRow(trimmedTableLines[0]) == ["Stat", "Value"] else {
            throw PikalyticsParseError.malformedTable("Base Stats")
        }

        let rows = try MarkdownParserSupport.markdownTableRows(named: "Base Stats", from: trimmedTableLines)
        guard !rows.isEmpty else {
            throw PikalyticsParseError.malformedTable("Base Stats")
        }

        return try rows.map { row in
            guard row.count == 2 else {
                throw PikalyticsParseError.malformedRow(row.joined(separator: " | "))
            }

            let label = MarkdownParserSupport.stripMarkdown(row[0])
            let valueText = MarkdownParserSupport.stripMarkdown(row[1])
            guard let value = Int(valueText) else {
                throw PikalyticsParseError.invalidValue("baseStat=\(row[1])")
            }
            return PokemonStat(label: label, value: value)
        }
    }
}
