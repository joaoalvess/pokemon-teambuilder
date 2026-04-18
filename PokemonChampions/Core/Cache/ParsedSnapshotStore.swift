import Foundation

actor ParsedSnapshotStore {
    struct LoadResult<Value: Codable & Sendable>: Sendable {
        let entry: CacheEntry<Value>
        let isStale: Bool
    }

    private let directory: URL
    private let fileManager: FileManager
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    private let clock: @Sendable () -> Date

    init(
        directory: URL? = nil,
        clock: @Sendable @escaping () -> Date = { Date() }
    ) throws {
        let fm = FileManager()
        let resolvedDir: URL
        if let directory {
            resolvedDir = directory
        } else {
            resolvedDir = try fm
                .url(for: .cachesDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
                .appending(path: "Snapshots", directoryHint: .isDirectory)
        }

        if !fm.fileExists(atPath: resolvedDir.path(percentEncoded: false)) {
            try fm.createDirectory(at: resolvedDir, withIntermediateDirectories: true)
        }

        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601

        self.directory = resolvedDir
        self.fileManager = fm
        self.encoder = e
        self.decoder = d
        self.clock = clock
    }

    func save<T: Codable & Sendable>(
        _ value: T,
        for key: String,
        policy: CachePolicy,
        provenance: SnapshotProvenance
    ) throws {
        let now = clock()
        let entry = CacheEntry(
            value: value,
            fetchedAt: now,
            expiresAt: policy.expirationDate(from: now),
            provenance: provenance
        )
        let data = try encoder.encode(entry)
        let url = fileURL(for: key)

        if fileManager.fileExists(atPath: url.path(percentEncoded: false)) {
            try? fileManager.removeItem(at: url)
        }

        do {
            try data.write(to: url, options: .atomic)
        } catch {
            try data.write(to: url)
        }
    }

    func load<T: Codable & Sendable>(_ type: T.Type, for key: String) throws -> CacheEntry<T>? {
        guard let entry = try loadRaw(type, for: key) else { return nil }
        guard clock() < entry.expiresAt else { return nil }
        return entry
    }

    func loadIncludingExpired<T: Codable & Sendable>(
        _ type: T.Type,
        for key: String
    ) throws -> LoadResult<T>? {
        guard let entry = try loadRaw(type, for: key) else { return nil }
        let isStale = clock() >= entry.expiresAt
        return LoadResult(entry: entry, isStale: isStale)
    }

    func remove(for key: String) throws {
        let url = fileURL(for: key)
        if fileManager.fileExists(atPath: url.path(percentEncoded: false)) {
            try fileManager.removeItem(at: url)
        }
    }

    func removeAll() throws {
        let contents = try fileManager.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
        for url in contents {
            try fileManager.removeItem(at: url)
        }
    }

    private func loadRaw<T: Codable & Sendable>(
        _ type: T.Type,
        for key: String
    ) throws -> CacheEntry<T>? {
        let url = fileURL(for: key)
        guard fileManager.fileExists(atPath: url.path(percentEncoded: false)) else { return nil }
        let data = try Data(contentsOf: url)
        return try decoder.decode(CacheEntry<T>.self, from: data)
    }

    private func fileURL(for key: String) -> URL {
        let safe = key.replacingOccurrences(of: "/", with: "_")
        return directory.appending(path: "\(safe).json")
    }
}
