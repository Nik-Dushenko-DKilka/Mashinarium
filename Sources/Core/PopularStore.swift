import Foundation

/// Popular projects, loaded one page at a time.
@MainActor
final class PopularStore: ObservableObject {
    @Published private(set) var repos: [Repo] = []
    @Published private(set) var updatedAt: Date?
    @Published private(set) var isLoading = false
    @Published private(set) var error: GitHubError?

    /// The last loaded page; 0 before the first one.
    @Published private(set) var page = 0
    @Published private(set) var hasMore = false
    @Published private(set) var moreError: GitHubError?

    private static let pageSize = 9
    private let client = GitHubClient()
    private let cache = DiskCache<[Repo]>(name: "popular")
    private let maxAge: TimeInterval = 30 * 60
    private var moreTask: Task<Void, Never>?

    init() {
        // A list of another length was cached with a different page size.
        if let entry = cache.load(), entry.value.count == Self.pageSize {
            showFirstPage(entry)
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
            let entry = DiskCache<[Repo]>.Entry(date: Date(), value: try await load(page: 1))
            showFirstPage(entry)
            error = nil
            cache.save(entry)
        } catch {
            if !Self.isCancellation(error) { self.error = error as? GitHubError ?? .unavailable }
        }
    }

    /// Loads the next page unless one is already on its way.
    func loadMore() {
        guard hasMore, !isLoading, moreTask == nil else { return }
        moreError = nil
        let next = page + 1
        moreTask = Task {
            do {
                let loaded = try await load(page: next)
                try Task.checkCancellation()
                // Star counts change between requests, so a project can turn up on two pages.
                let known = Set(repos.map(\.id))
                repos += loaded.filter { !known.contains($0.id) }
                page = next
                hasMore = Self.isFull(loaded, page: next)
            } catch {
                // After a refresh the task belongs to the old list and must not touch the new one.
                if Task.isCancelled { return }
                moreError = error as? GitHubError ?? .unavailable
            }
            moreTask = nil
        }
    }

    private func load(page: Int) async throws -> [Repo] {
        try await client.popularRepos(page: page, pageSize: Self.pageSize)
    }

    private func showFirstPage(_ entry: DiskCache<[Repo]>.Entry) {
        moreTask?.cancel()
        moreTask = nil
        moreError = nil
        repos = entry.value
        updatedAt = entry.date
        page = 1
        hasMore = Self.isFull(entry.value, page: 1)
    }

    private static func isFull(_ repos: [Repo], page: Int) -> Bool {
        repos.count == pageSize && (page + 1) * pageSize <= GitHubClient.maxSearchResults
    }

    private static func isCancellation(_ error: Error) -> Bool {
        error is CancellationError || (error as? URLError)?.code == .cancelled
    }
}
