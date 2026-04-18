import Foundation

nonisolated final class FixtureBundleMarker: NSObject {}

nonisolated enum FixtureLoader {
    nonisolated static func text(named name: String) throws -> String {
        try String(contentsOf: url(named: name), encoding: .utf8)
    }

    nonisolated static func data(named name: String) throws -> Data {
        try Data(contentsOf: url(named: name))
    }

    private nonisolated static func url(named name: String) throws -> URL {
        let bundle = Bundle(for: FixtureBundleMarker.self)
        if let resourceURL = bundle.url(forResource: name, withExtension: nil, subdirectory: "Fixtures") {
            return resourceURL
        }
        if let resourceURL = bundle.url(forResource: name, withExtension: nil) {
            return resourceURL
        }

        let fileURL = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appending(path: "Fixtures/\(name)")

        guard FileManager.default.fileExists(atPath: fileURL.path(percentEncoded: false)) else {
            throw NSError(domain: "FixtureLoader", code: 404, userInfo: [NSLocalizedDescriptionKey: "Fixture \(name) not found"])
        }

        return fileURL
    }
}
