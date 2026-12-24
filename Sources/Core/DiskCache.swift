import Foundation

/// Keeps loaded data on disk, so the app opens with content and rarely calls GitHub.
struct DiskCache<Value: Codable> {
    struct Entry: Codable {
        let date: Date
        let value: Value

        func isFresh(for maxAge: TimeInterval) -> Bool { Date().timeIntervalSince(date) < maxAge }
    }

    private let url: URL

    init(name: String) {
        url = URL.cachesDirectory.appending(path: "Mashinarium/\(name).json")
    }

    func load() -> Entry? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(Entry.self, from: data)
    }

    func save(_ entry: Entry) {
        try? FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true)
        try? JSONEncoder().encode(entry).write(to: url, options: .atomic)
    }
}

enum DiskCacheFolder {
    /// Keeps the `limit` newest entries whose names start with `prefix` and deletes the older ones.
    static func trim(prefix: String, to limit: Int) {
        let folder = URL.cachesDirectory.appending(path: "Mashinarium")
        let files =
            (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.contentModificationDateKey])) ?? []
        func savedAt(_ file: URL) -> Date {
            (try? file.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
        }
        let newestFirst = files.filter { $0.lastPathComponent.hasPrefix(prefix) }
            .map { (file: $0, date: savedAt($0)) }
            .sorted { $0.date > $1.date }
        for old in newestFirst.dropFirst(limit) { try? FileManager.default.removeItem(at: old.file) }
    }
}
