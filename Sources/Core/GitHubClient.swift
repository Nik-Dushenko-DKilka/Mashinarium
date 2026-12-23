import Foundation

enum GitHubError: Error {
    case rateLimited, unavailable
}

struct GitHubClient {
    private struct SearchResponse: Decodable { let items: [Repo] }

    /// Most starred repositories among those created in the last `days` days.
    func popularRepos(days: Int = 7, limit: Int = 10) async throws -> [Repo] {
        let since = Date().addingTimeInterval(-Double(days) * 86_400)
            .formatted(.iso8601.year().month().day())
        var components = URLComponents(string: "https://api.github.com/search/repositories")!
        components.queryItems = [
            .init(name: "q", value: "created:>=\(since)"),
            .init(name: "sort", value: "stars"),
            .init(name: "order", value: "desc"),
            .init(name: "per_page", value: String(limit)),
        ]
        var request = URLRequest(url: components.url!, timeoutInterval: 20)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("Mashinarium", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await URLSession.shared.data(for: request)
        switch (response as? HTTPURLResponse)?.statusCode {
        case 200: break
        case 403, 429: throw GitHubError.rateLimited
        default: throw GitHubError.unavailable
        }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return try decoder.decode(SearchResponse.self, from: data).items
    }
}
