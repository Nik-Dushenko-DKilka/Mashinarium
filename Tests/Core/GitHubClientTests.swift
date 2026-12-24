import Foundation
import Testing
@testable import Mashinarium

struct GitHubClientTests {
    private let client = GitHubClient()
    private let repo = Samples.repo()
    init() { Sandbox.reset() }

    // MARK: Popular projects

    @Test func asksForTheMostStarredNewProjects() async throws {
        FakeGitHub.answer { _ in Samples.page(1...2) }
        let repos = try await client.popularRepos(page: 3, pageSize: 9)
        #expect(repos.map(\.id) == [1, 2])

        let request = try #require(FakeGitHub.requests.first)
        let url = try #require(request.url)
        #expect(FakeGitHub.requests.count == 1)
        #expect(url.absoluteString.hasPrefix("https://api.github.com/search/repositories?"))
        #expect(url.queryValue("sort") == "stars" && url.queryValue("order") == "desc")
        #expect(url.queryValue("per_page") == "9" && url.queryValue("page") == "3")
        #expect(request.value(forHTTPHeaderField: "Accept") == "application/vnd.github+json")
        #expect(request.value(forHTTPHeaderField: "User-Agent") == "Mashinarium")
        #expect(request.value(forHTTPHeaderField: "Authorization") == nil)
        #expect(request.timeoutInterval == 20)
    }

    @Test(arguments: [7, 30])
    func looksBackTheGivenNumberOfDays(days: Int) async throws {
        FakeGitHub.answer { _ in Samples.page(1...1) }
        _ = try await client.popularRepos(days: days, page: 1, pageSize: 9)
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX"); format.timeZone = .gmt; format.dateFormat = "yyyy-MM-dd"
        let expected = format.string(from: Date().addingTimeInterval(-Double(days) * 24 * 60 * 60))
        #expect(FakeGitHub.requests.first?.url?.queryValue("q") == "created:>=\(expected)")
    }

    @Test func readsEveryField() async throws {
        FakeGitHub.answer { _ in
            .json(["items": [Samples.repoJSON(9, changes: ["homepage": "https://a.test", "archived": true])]])
        }
        let repo = try #require(try await client.popularRepos(page: 1, pageSize: 9).first)
        let expected = Samples.repo(9, homepage: "https://a.test", topics: ["cli"], archived: true)
        #expect(String(describing: repo) == String(describing: expected))
    }

    @Test func acceptsMissingOptionalFields() async throws {
        FakeGitHub.answer { _ in
            .json([
                "items": [
                    Samples.repoJSON(1, changes: ["description": NSNull(), "language": NSNull(), "license": NSNull(), "topics": NSNull()])
                ]
            ])
        }
        let repo = try #require(try await client.popularRepos(page: 1, pageSize: 9).first)
        #expect(repo.description == nil && repo.language == nil && repo.license == nil && repo.topics == nil)
    }

    @Test(arguments: [(403, GitHubError.rateLimited), (429, .rateLimited), (404, .notFound), (500, .unavailable), (301, .unavailable)])
    func explainsFailedAnswers(status: Int, expected: GitHubError) async {
        FakeGitHub.answer { _ in .status(status) }
        await #expect(throws: expected) { try await client.popularRepos(page: 1, pageSize: 9) }
    }

    @Test func rejectsUnreadableAnswers() async {
        FakeGitHub.answer { _ in .text("<html>") }
        await #expect(throws: DecodingError.self) { try await client.popularRepos(page: 1, pageSize: 9) }
    }

    // MARK: Project details

    /// Usual answers, except for the given path ending.
    private func answer(_ ending: String, _ reply: FakeGitHub.Reply) {
        FakeGitHub.answer { $0.path().hasSuffix(ending) ? reply : Samples.project($0) }
    }

    @Test func collectsAllDetails() async throws {
        FakeGitHub.answer(Samples.project)
        let details = try await client.details(of: repo)
        #expect(details.watchersCount == 42)
        #expect(details.contributors.map(\.login) == ["person-1", "person-2", "person-3"])
        #expect(details.contributors.first?.contributions == 99)
        #expect(details.languages.map(\.name) == ["Swift", "C"])
        #expect(details.languages.map(\.share) == [0.75, 0.25])
        #expect(details.languages.first?.id == "Swift")
        #expect(details.release?.tagName == "v1.2" && details.release?.publishedAt == Samples.date)
        #expect(details.readme.summary?.hasPrefix("This tool turns long recordings") == true)
        #expect(details.readme.images.map(\.absoluteString) == ["https://raw.githubusercontent.com/alice/project-1/HEAD/docs/window.png"])
        #expect(FakeGitHub.requests.count == 5)
        #expect(FakeGitHub.requests(to: "/repos/alice/project-1/contributors").first?.url?.queryValue("per_page") == "100")
    }

    @Test func showsEightPeopleAndCountsAllButBots() async throws {
        answer("/contributors", .json([Samples.personJSON(50, type: "Bot")] + (1...12).map { Samples.personJSON($0) }))
        let details = try await client.details(of: repo)
        #expect(details.contributors.map(\.id) == Array(1...8))
        #expect(details.contributorsCount == 12)
    }

    @Test func anEmptyRepositoryHasNoContributors() async throws {
        answer("/contributors", .status(204))
        let details = try await client.details(of: repo)
        #expect(details.contributors.isEmpty && details.contributorsCount == 0)
    }

    @Test func showsSixMainLanguages() async throws {
        answer("/languages", .json(["A": 300, "B": 250, "C": 150, "D": 100, "E": 90, "F": 60, "G": 45, "Tiny": 5]))
        let languages = try await client.details(of: repo).languages
        #expect(languages.map(\.name) == ["A", "B", "C", "D", "E", "F"])
        #expect(languages.first?.share == 0.3)
    }

    @Test func dropsLanguagesBelowOnePercent() async throws {
        answer("/languages", .json(["Main": 9_801, "Exactly": 100, "Below": 99]))
        #expect(try await client.details(of: repo).languages.map(\.name) == ["Main", "Exactly"])
    }

    @Test func languageNamesStayAsTheyAre() async throws {
        answer("/languages", .json(["Objective_c_name": 1]))
        #expect(try await client.details(of: repo).languages.map(\.name) == ["Objective_c_name"])
    }

    @Test func noLanguagesIsFine() async throws {
        answer("/languages", .json([String: Int]()))
        #expect(try await client.details(of: repo).languages.isEmpty)
    }

    @Test func noReleaseIsFine() async throws {
        answer("/releases/latest", .status(404))
        #expect(try await client.details(of: repo).release == nil)
    }

    @Test(arguments: ["/contributors", "/languages", "/releases/latest", "/README.md", "/repos/alice/project-1"])
    func anyFailedPartFailsTheWhole(path: String) async {
        answer(path, .status(403))
        await #expect(throws: GitHubError.rateLimited) { try await client.details(of: repo) }
    }

    @Test func findsAReadmeWithAnotherFileName() async throws {
        FakeGitHub.answer { url in
            if url.path().hasSuffix("/README.md") { return .status(404) }
            return url.path().hasSuffix("/readme") ? .text(Samples.readme) : Samples.project(url)
        }
        #expect(try await client.details(of: repo).readme.summary?.hasPrefix("This tool") == true)
        let request = FakeGitHub.requests(to: "/repos/alice/project-1/readme").first
        #expect(request?.value(forHTTPHeaderField: "Accept") == "application/vnd.github.raw+json")
    }

    @Test func noReadmeIsFine() async throws {
        FakeGitHub.answer { $0.path().lowercased().contains("readme") ? .status(404) : Samples.project($0) }
        let readme = try await client.details(of: repo).readme
        #expect(readme.summary == nil && readme.highlights.isEmpty && readme.requirements == nil && readme.images.isEmpty)
    }

    @Test func theDescriptionIsNotRepeatedInTheSummary() async throws {
        FakeGitHub.answer(Samples.project)
        let known = Samples.repo(description: "This tool turns long recordings into short summaries that are easy to read and to share.")
        #expect(try await client.details(of: known).readme.summary == nil)
    }
}
