import AppKit
@testable import Mashinarium

enum Samples {
    static let date = Date(timeIntervalSince1970: 1_750_000_000)  // 15 June 2025

    static func repo(
        _ id: Int = 1, name: String? = nil, description: String? = "A small tool", homepage: String? = nil,
        stars: Int = 1234, language: String? = "Swift",
        license: Repo.License? = .init(name: "MIT License", spdxId: "MIT"),
        topics: [String]? = nil, archived: Bool = false
    ) -> Repo {
        let name = name ?? "project-\(id)"
        return Repo(
            id: id, name: name, fullName: "alice/\(name)",
            owner: .init(
                login: "alice", avatarUrl: URL(string: "https://pictures.test/alice")!,
                htmlUrl: URL(string: "https://github.com/alice")!),
            description: description, htmlUrl: URL(string: "https://github.com/alice/\(name)")!,
            homepage: homepage, stargazersCount: stars, forksCount: 56, openIssuesCount: 7,
            language: language, license: license, topics: topics, archived: archived,
            createdAt: date, pushedAt: date)
    }

    /// A repository the way GitHub sends it.
    static func repoJSON(_ id: Int, name: String? = nil, changes: [String: Any] = [:]) -> [String: Any] {
        let name = name ?? "project-\(id)"
        return [
            "id": id, "name": name, "full_name": "alice/\(name)",
            "owner": ["login": "alice", "avatar_url": "https://pictures.test/alice", "html_url": "https://github.com/alice"],
            "description": "A small tool", "html_url": "https://github.com/alice/\(name)", "homepage": NSNull(),
            "stargazers_count": 1234, "forks_count": 56, "open_issues_count": 7, "language": "Swift",
            "license": ["name": "MIT License", "spdx_id": "MIT"], "topics": ["cli"], "archived": false,
            "created_at": "2025-06-15T15:06:40Z", "pushed_at": "2025-06-15T15:06:40Z",
        ].merging(changes) { $1 }
    }

    static func page(_ ids: ClosedRange<Int>) -> FakeGitHub.Reply { .json(["items": ids.map { repoJSON($0) }]) }

    /// Search answers in full pages of nine: 1–9, 10–18 and so on.
    static func fullPages(_ url: URL) -> FakeGitHub.Reply {
        guard url.path() == "/search/repositories" else { return project(url) }
        let page = Int(url.queryValue("page") ?? "")!
        return self.page((page - 1) * 9 + 1...page * 9)
    }

    static func personJSON(_ id: Int, type: String = "User") -> [String: Any] {
        [
            "id": id, "login": "person-\(id)", "avatar_url": "https://pictures.test/\(id)",
            "html_url": "https://github.com/person-\(id)", "contributions": 100 - id, "type": type,
        ]
    }

    static let readme = """
        # Project
        This tool turns long recordings into short summaries that are easy to read and to share.

        ## Features
        - **Fast**: finishes an hour of audio in one minute
        - **Private**: nothing ever leaves your computer

        ## Installation
        You will need Python 3.12 or newer.

        ![Main window](docs/window.png)
        """

    /// All answers behind one project page.
    static func project(_ url: URL) -> FakeGitHub.Reply {
        switch url.path() {
        case let path where path.hasSuffix("/contributors"): .json((1...3).map { personJSON($0) })
        case let path where path.hasSuffix("/languages"): .json(["Swift": 750, "C": 250])
        case let path where path.hasSuffix("/releases/latest"):
            .json(["tag_name": "v1.2", "published_at": "2025-06-15T15:06:40Z", "assets": []])
        case let path where path.hasSuffix("/README.md"): .text(readme)
        case let path where path.hasPrefix("/repos/"): .json(["subscribers_count": 42])
        default: .status(404)
        }
    }

    /// A plain red picture.
    static func picture(width: Int, height: Int) -> Data {
        let image = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        let context = NSGraphicsContext(bitmapImageRep: image)!.cgContext
        context.setFillColor(CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        return image.representation(using: .png, properties: [:])!
    }

    static let details = ProjectDetails(
        watchersCount: 42, contributors: [], contributorsCount: 0, languages: [], release: nil, readme: .empty)
}
