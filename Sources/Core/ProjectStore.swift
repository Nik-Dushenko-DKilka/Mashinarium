import Foundation

@MainActor
final class ProjectStore: ObservableObject {
    /// A visited project takes 1–4 KB on disk, so this many stay below 200 KB.
    static let maxCachedProjects = 50

    @Published private(set) var details: ProjectDetails?
    @Published private(set) var isLoading = false
    @Published private(set) var error: GitHubError?

    private let repo: Repo
    private let client = GitHubClient()
    private let cache: DiskCache<ProjectDetails>
    private let maxAge: TimeInterval = 6 * 60 * 60

    init(repo: Repo) {
        self.repo = repo
        cache = DiskCache(name: "project-\(repo.id)")
    }

    func load() async {
        guard !isLoading else { return }
        let cached = cache.load()
        details = cached?.value
        if let cached, cached.isFresh(for: maxAge) { return }

        isLoading = true
        error = nil
        defer { isLoading = false }
        do {
            let loaded = try await client.details(of: repo)
            details = loaded
            cache.save(.init(date: Date(), value: loaded))
            DiskCacheFolder.trim(prefix: "project-", to: Self.maxCachedProjects)
        } catch {
            if Task.isCancelled { return }
            self.error = error as? GitHubError ?? .unavailable
        }
    }
}
