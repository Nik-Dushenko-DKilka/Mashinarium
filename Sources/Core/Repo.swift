import Foundation

struct Repo: Codable, Identifiable {
    struct Owner: Codable {
        let login: String
        let avatarUrl: URL
    }

    let id: Int
    let name: String
    let owner: Owner
    let description: String?
    let htmlUrl: URL
    let stargazersCount: Int
    let language: String?
}
