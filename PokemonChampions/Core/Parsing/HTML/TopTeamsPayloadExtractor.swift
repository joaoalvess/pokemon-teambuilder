import Foundation

nonisolated struct TopTeamsPayloadExtractor: Sendable {
    private let assignmentMarker = "window.__TOPTEAMS_DATA__"

    nonisolated func extract(from html: String) throws -> String {
        guard let markerRange = html.range(of: assignmentMarker) else {
            throw PikalyticsParseError.missingField(assignmentMarker)
        }

        guard let equalsIndex = html[markerRange.upperBound...].firstIndex(of: "=") else {
            throw PikalyticsParseError.missingField("window.__TOPTEAMS_DATA__ assignment")
        }

        guard let startIndex = html[html.index(after: equalsIndex)...].firstIndex(of: "{") else {
            throw PikalyticsParseError.missingField("window.__TOPTEAMS_DATA__ opening brace")
        }

        var depth = 0
        var inString = false
        var escaping = false

        for index in html[startIndex...].indices {
            let character = html[index]

            if inString {
                if escaping {
                    escaping = false
                    continue
                }

                switch character {
                case "\\":
                    escaping = true
                case "\"":
                    inString = false
                default:
                    continue
                }
            } else {
                switch character {
                case "\"":
                    inString = true
                case "{":
                    depth += 1
                case "}":
                    depth -= 1
                    if depth == 0 {
                        return String(html[startIndex...index])
                    }
                default:
                    continue
                }
            }
        }

        throw PikalyticsParseError.invalidValue("unbalanced topteams payload")
    }
}
