import Foundation

enum GitHubError: Error {
    case rateLimited, notFound, rejected, unavailable
}

struct GitHubClient {
    static let maxContributors = 100
    /// GitHub search never returns more than this many results in total.
    static let maxSearchResults = 1000

    private struct SearchResponse: Decodable { let items: [Repo] }
    private struct Commit: Decodable { let sha: String }
    private struct Watchers: Decodable { let subscribersCount: Int }

    /// Most starred repositories among those created in the last `days` days.
    func popularRepos(days: Int = 7, page: Int, pageSize: Int) async throws -> [Repo] {
        let response: SearchResponse = try await get(
            "search/repositories",
            query: [
                "q": Self.createdWithin(days: days), "sort": "stars", "order": "desc",
                "per_page": String(pageSize), "page": String(page),
            ])
        return response.items
    }

    static func createdWithin(days: Int, now: Date = Date()) -> String {
        let since = now.addingTimeInterval(-Double(days) * 86_400).formatted(.iso8601.year().month().day())
        return "created:>=\(since)"
    }

    func searchRepos(_ query: SearchQuery, page: Int, pageSize: Int) async throws -> [Repo] {
        do {
            let response: SearchResponse = try await get(
                "search/repositories",
                query: [
                    "q": query.parameter(), "per_page": String(pageSize), "page": String(page),
                ].merging(query.order.parameters) { $1 })
            return response.items
        } catch GitHubError.rejected {
            return []  // GitHub cannot read such a query, so nothing matches it
        }
    }

    /// A page that is not full is the last one, and so is the last page within the search limit.
    static func hasPage(after page: Int, count: Int, pageSize: Int) -> Bool {
        count == pageSize && (page + 1) * pageSize <= maxSearchResults
    }

    func details(of repo: Repo) async throws -> ProjectDetails {
        async let watchers: Watchers = get("repos/\(repo.fullName)")
        async let contributors = contributors(of: repo)
        async let languages = languages(of: repo)
        async let release = latestRelease(of: repo)
        async let readme = readme(of: repo)
        return try await ProjectDetails(
            watchersCount: watchers.subscribersCount,
            contributors: Array(contributors.prefix(8)),
            contributorsCount: contributors.count,
            languages: languages, release: release, readme: readme)
    }

    private func contributors(of repo: Repo) async throws -> [Contributor] {
        let all: [Contributor] = try await get(
            "repos/\(repo.fullName)/contributors",
            query: [
                "per_page": String(Self.maxContributors)
            ])
        return all.filter { $0.type != "Bot" }
    }

    private func languages(of repo: Repo) async throws -> [LanguageShare] {
        let bytes: [String: Int] = try await get("repos/\(repo.fullName)/languages")
        let total = Double(max(bytes.values.reduce(0, +), 1))
        return bytes.map { LanguageShare(name: $0.key, share: Double($0.value) / total) }
            .filter { $0.share >= 0.01 }
            .sorted { $0.share > $1.share }
            .prefix(6).map { $0 }
    }

    func latestRelease(of repo: Repo) async throws -> Release? {
        do {
            return try await get("repos/\(repo.fullName)/releases/latest")
        } catch GitHubError.notFound {
            return nil
        }
    }

    func latestCommit(of repo: Repo) async throws -> String {
        let commit: Commit = try await get("repos/\(repo.fullName)/commits/HEAD")
        return commit.sha
    }

    /// The raw file host has no hourly API limit, so it is tried first.
    private func readme(of repo: Repo) async throws -> ReadmeDigest {
        let base = URL(string: "https://raw.githubusercontent.com/\(repo.fullName)/HEAD/")!
        do {
            let data: Data
            do {
                data = try await load(URLRequest(url: base.appending(path: "README.md")))
            } catch GitHubError.notFound {
                data = try await load(request("repos/\(repo.fullName)/readme", accept: "application/vnd.github.raw+json"))
            }
            return ReadmeDigest(
                markdown: String(decoding: data, as: UTF8.self),
                baseURL: base, knownDescription: repo.description)
        } catch GitHubError.notFound {
            return .empty
        }
    }
}

// MARK: - Requests

private extension GitHubClient {
    func get<T: Decodable>(_ path: String, query: [String: String] = [:]) async throws -> T {
        let data = try await load(request(path, query: query, accept: "application/vnd.github+json"))
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        // Language names are dictionary keys and must stay as they are.
        if T.self != [String: Int].self { decoder.keyDecodingStrategy = .convertFromSnakeCase }
        // An empty repository answers "no content" instead of an empty list.
        return try decoder.decode(T.self, from: data.isEmpty ? Data("[]".utf8) : data)
    }

    func request(_ path: String, query: [String: String] = [:], accept: String) -> URLRequest {
        var url = URL(string: "https://api.github.com/\(path)")!
        if !query.isEmpty {
            url.append(queryItems: query.sorted { $0.key < $1.key }.map { .init(name: $0.key, value: $0.value) })
            // A plain "+" would reach GitHub as a space and turn "c++" into "c".
            var parts = URLComponents(url: url, resolvingAgainstBaseURL: false)!
            parts.percentEncodedQuery = parts.percentEncodedQuery?.replacing("+", with: "%2B")
            url = parts.url!
        }
        var request = URLRequest(url: url, timeoutInterval: 20)
        request.setValue(accept, forHTTPHeaderField: "Accept")
        return request
    }

    func load(_ request: URLRequest) async throws -> Data {
        var request = request
        request.setValue("Mashinarium", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        switch (response as? HTTPURLResponse)?.statusCode {
        case 200, 204: return data
        case 403, 429: throw GitHubError.rateLimited
        case 404: throw GitHubError.notFound
        case 422: throw GitHubError.rejected
        default: throw GitHubError.unavailable
        }
    }
}
