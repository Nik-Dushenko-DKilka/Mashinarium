import Foundation

/// Last loaded list on disk, so the app opens with content and rarely calls GitHub.
struct RepoCache {
    struct Entry: Codable {
        let date: Date
        let repos: [Repo]
    }

    private let url = URL.cachesDirectory.appending(path: "Mashinarium/popular.json")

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
