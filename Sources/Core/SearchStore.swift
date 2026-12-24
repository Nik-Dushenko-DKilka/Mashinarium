import Foundation

/// Searches GitHub shortly after the typing stops and loads the results one page at a time.
@MainActor
final class SearchStore: ObservableObject {
    struct Results {
        let query: SearchQuery
        var repos: [Repo]
        var page = 1
        var hasMore: Bool
    }

    @Published var text = "" {
        didSet { queryChanged() }
    }
    @Published var filters = SearchFilters() {
        didSet { queryChanged() }
    }
    @Published var order = SearchOrder() {
        didSet { queryChanged() }
    }
    /// The last results stay on screen until new ones arrive.
    @Published private(set) var results: Results?
    /// True from the first typed letter until the answer.
    @Published private(set) var isLoading = false
    @Published private(set) var error: GitHubError?
    @Published private(set) var moreError: GitHubError?

    @Published private(set) var recent = RecentSearches()

    private var query = SearchQuery(text: "")
    private static let pageSize = 9
    private static let maxRemembered = 20
    private let delay: Duration
    private let client = GitHubClient()
    /// Recent searches, newest last: GitHub allows only ten requests a minute.
    private var remembered: [Results] = []
    private var task: Task<Void, Never>?
    private var moreTask: Task<Void, Never>?

    init(delay: Duration = .milliseconds(500)) { self.delay = delay }

    func clearRecent() { recent.clear() }

    /// Starts over with a ready text, such as a tag, without waiting for more letters.
    func search(for text: String) {
        filters = SearchFilters()
        order = SearchOrder()
        self.text = text
        if isLoading { search(after: .zero) }
    }

    func retry() { search(after: .zero) }

    /// Loads the next page unless something is already on its way.
    func loadMore() {
        guard let current = results, current.hasMore, !isLoading, moreTask == nil else { return }
        moreError = nil
        moreTask = Task {
            do {
                var next = current
                next.page += 1
                let loaded = try await load(current.query, page: next.page)
                try Task.checkCancellation()
                let known = Set(next.repos.map(\.id))
                next.repos += loaded.filter { !known.contains($0.id) }
                next.hasMore = GitHubClient.hasPage(after: next.page, count: loaded.count, pageSize: Self.pageSize)
                show(next)
            } catch {
                if Task.isCancelled { return }
                moreError = error as? GitHubError ?? .unavailable
            }
            moreTask = nil
        }
    }

    private func queryChanged() {
        let query = SearchQuery(
            text: text.trimmingCharacters(in: .whitespacesAndNewlines), filters: filters, order: order)
        guard query != self.query else { return }
        self.query = query
        if query.text.isEmpty || remembered.contains(where: { $0.query == query }) {
            stop()
            isLoading = false
            results = remembered.last { $0.query == query }
            noteSuccess()
        } else {
            search(after: delay)
        }
    }

    private func search(after delay: Duration) {
        stop()
        isLoading = true
        let query = query
        task = Task {
            do {
                try await Task.sleep(for: delay)
                let loaded = try await load(query, page: 1)
                try Task.checkCancellation()
                show(
                    Results(
                        query: query, repos: loaded,
                        hasMore: GitHubClient.hasPage(after: 1, count: loaded.count, pageSize: Self.pageSize)))
                noteSuccess()
            } catch {
                if Task.isCancelled { return }
                results = nil
                self.error = error as? GitHubError ?? .unavailable
            }
            isLoading = false
        }
    }

    private func stop() {
        task?.cancel()
        moreTask?.cancel()
        moreTask = nil
        error = nil
        moreError = nil
    }

    private func show(_ new: Results) {
        results = new
        remembered.removeAll { $0.query == new.query }
        remembered = (remembered + [new]).suffix(Self.maxRemembered)
    }

    private func noteSuccess() {
        if let results, !results.repos.isEmpty { recent.add(results.query.text) }
    }

    private func load(_ query: SearchQuery, page: Int) async throws -> [Repo] {
        try await client.searchRepos(query, page: page, pageSize: Self.pageSize)
    }
}
