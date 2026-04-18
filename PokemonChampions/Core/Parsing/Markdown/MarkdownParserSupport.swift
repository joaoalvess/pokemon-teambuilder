import Foundation

nonisolated enum MarkdownParserSupport {
    nonisolated static func normalizedLines(_ markdown: String) -> [String] {
        markdown
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .components(separatedBy: "\n")
    }

    nonisolated static func firstIndex(of heading: String, in lines: [String]) -> Int? {
        lines.firstIndex { $0.trimmingCharacters(in: .whitespaces) == heading }
    }

    nonisolated static func sectionLines(
        afterHeading heading: String,
        in lines: [String],
        stopAtPrefixes: [String] = ["## "]
    ) throws -> [String] {
        guard let headingIndex = firstIndex(of: heading, in: lines) else {
            throw PikalyticsParseError.missingSection(heading)
        }

        var collected: [String] = []
        for line in lines[(headingIndex + 1)...] {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if stopAtPrefixes.contains(where: { trimmed.hasPrefix($0) }) {
                break
            }
            collected.append(line)
        }
        return collected
    }

    nonisolated static func markdownTableRows(named name: String, from sectionLines: [String]) throws -> [[String]] {
        let tableLines = sectionLines
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .filter { $0.hasPrefix("|") }

        guard tableLines.count >= 2 else {
            throw PikalyticsParseError.malformedTable(name)
        }

        var rows: [[String]] = []
        for line in tableLines.dropFirst(2) {
            guard let row = parseTableRow(line), !row.isEmpty else {
                throw PikalyticsParseError.malformedRow(line)
            }
            rows.append(row)
        }
        return rows
    }

    nonisolated static func parseTableRow(_ line: String) -> [String]? {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        guard trimmed.hasPrefix("|"), trimmed.hasSuffix("|") else { return nil }
        return trimmed
            .dropFirst()
            .dropLast()
            .split(separator: "|", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }
    }

    nonisolated static func extractURL(from text: String) -> URL? {
        if let openParen = text.lastIndex(of: "("),
           let closeParen = text[text.index(after: openParen)...].firstIndex(of: ")") {
            let candidate = text[text.index(after: openParen)..<closeParen]
            if let url = URL(string: String(candidate)) {
                return url
            }
        }

        let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        if let match = detector?.firstMatch(in: text, options: [], range: range) {
            return match.url
        }
        return nil
    }

    nonisolated static func stripMarkdown(_ text: String) -> String {
        text
            .replacingOccurrences(of: "**", with: "")
            .replacingOccurrences(of: "*", with: "")
            .replacingOccurrences(of: "`", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    nonisolated static func trimmedNonEmptyLines(_ lines: [String]) -> [String] {
        lines
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }
}
