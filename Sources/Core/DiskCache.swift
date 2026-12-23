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
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                 withIntermediateDirectories: true)
        try? JSONEncoder().encode(entry).write(to: url, options: .atomic)
    }
}
