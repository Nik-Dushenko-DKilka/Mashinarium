import Foundation

struct Contributor: Codable, Identifiable {
    let id: Int
    let login: String
    let avatarUrl: URL
    let htmlUrl: URL
    let contributions: Int
    let type: String
}

struct Release: Codable {
    /// A file attached to the release.
    struct Asset: Codable, Equatable {
        let name: String
        let size: Int
        let browserDownloadUrl: URL
        /// "sha256:…"; files uploaded before the summer of 2025 have none.
        let digest: String?
    }

    let tagName: String
    let publishedAt: Date?
    /// Missing in answers cached by earlier versions of the app.
    var assets: [Asset]?
}

struct LanguageShare: Codable, Identifiable {
    let name: String
    let share: Double
    var id: String { name }
}

/// What the project page shows on top of the data already in `Repo`.
struct ProjectDetails: Codable {
    let watchersCount: Int
    /// The most active people; `contributorsCount` covers everyone, up to 100.
    let contributors: [Contributor]
    let contributorsCount: Int
    let languages: [LanguageShare]
    let release: Release?
    let readme: ReadmeDigest
}
