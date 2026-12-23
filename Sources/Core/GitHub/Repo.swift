import Foundation

struct Repo: Codable, Identifiable {
    struct Owner: Codable {
        let login: String
        let avatarUrl: URL
        let htmlUrl: URL
    }

    struct License: Codable {
        let name: String
        let spdxId: String?
    }

    let id: Int
    let name: String
    let fullName: String
    let owner: Owner
    let description: String?
    let htmlUrl: URL
    let homepage: String?
    let stargazersCount: Int
    let forksCount: Int
    /// GitHub counts open pull requests here too.
    let openIssuesCount: Int
    let language: String?
    let license: License?
    let topics: [String]?
    let archived: Bool
    let createdAt: Date
    let pushedAt: Date

    var websiteURL: URL? {
        guard let homepage, let url = URL(string: homepage),
            ["http", "https"].contains(url.scheme), url.host() != nil
        else { return nil }
        return url
    }
}
