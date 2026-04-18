import Foundation

nonisolated enum TopTeamsArchetypeLabel {
    nonisolated static func displayName(for key: String) -> String {
        switch key {
        case "trick-room":
            return "Trick Room"
        case "perish-trap":
            return "Perish Trap"
        default:
            return key
                .split(separator: "-")
                .map { $0.capitalized }
                .joined(separator: " ")
        }
    }
}
