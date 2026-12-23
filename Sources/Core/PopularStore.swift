import Foundation

@MainActor
final class PopularStore: ObservableObject {
    @Published private(set) var repos: [Repo] = []
    @Published private(set) var updatedAt: Date?
    @Published private(set) var isLoading = false
    @Published private(set) var error: GitHubError?

    private let client = GitHubClient()
    private let cache = DiskCache<[Repo]>(name: "popular")
    private let maxAge: TimeInterval = 30 * 60

    init() {
        if let entry = cache.load() {
            repos = entry.value
            updatedAt = entry.date
        }
    }

    func refreshIfStale() async {
        if let updatedAt, Date().timeIntervalSince(updatedAt) < maxAge { return }
        await refresh()
    }

    func refresh() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let entry = DiskCache<[Repo]>.Entry(date: Date(), value: try await client.popularRepos())
            repos = entry.value
            updatedAt = entry.date
            error = nil
            cache.save(entry)
        } catch is CancellationError {
        } catch let failure as URLError where failure.code == .cancelled {
        } catch {
            self.error = error as? GitHubError ?? .unavailable
        }
    }
}
