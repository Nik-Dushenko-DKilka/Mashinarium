import Foundation

/// Projects the person has saved, newest first.
@MainActor
final class SavedStore: ObservableObject {
    @Published private(set) var repos: [Repo] = []

    /// Application Support, because macOS may clear the caches folder at any time.
    private let url = URL.applicationSupportDirectory.appending(path: "Mashinarium/saved.json")

    init() {
        guard let data = try? Data(contentsOf: url) else { return }
        do {
            repos = try JSONDecoder().decode([Repo].self, from: data)
        } catch {
            // Keep an unreadable list aside, so the next save does not overwrite it.
            let backup = url.deletingLastPathComponent().appending(path: "saved-\(Int(Date().timeIntervalSince1970)).json")
            try? FileManager.default.moveItem(at: url, to: backup)
        }
    }

    func contains(_ repo: Repo) -> Bool {
        repos.contains { $0.id == repo.id }
    }

    func toggle(_ repo: Repo) {
        let others = repos.filter { $0.id != repo.id }
        let updated = others.count == repos.count ? [repo] + repos : others
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(updated).write(to: url, options: .atomic)
            repos = updated  // the bookmark changes only once it is really stored
        } catch {
            NSLog("Saving projects failed: %@", error.localizedDescription)
        }
    }
}
