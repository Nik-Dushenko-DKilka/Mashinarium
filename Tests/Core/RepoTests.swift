import Foundation
import Testing
@testable import Mashinarium

struct RepoTests {
    @Test(arguments: [
        ("https://example.com", true), ("http://example.com/path?a=1", true),
        ("", false), ("example.com", false), ("ftp://example.com", false), ("https://", false),
        ("javascript:alert(1)", false), ("file:///etc/passwd", false), ("not a link", false),
    ])
    func onlyWebAddressesBecomeLinks(homepage: String, isLink: Bool) {
        #expect(Samples.repo(homepage: homepage).websiteURL?.absoluteString == (isLink ? homepage : nil))
    }

    @Test func missingHomepageIsNoLink() { #expect(Samples.repo(homepage: nil).websiteURL == nil) }

    @Test func survivesSavingAndLoading() throws {
        let repo = Samples.repo(5, homepage: "https://example.com", topics: ["a", "b"], archived: true)
        let copy = try JSONDecoder().decode(Repo.self, from: JSONEncoder().encode(repo))
        #expect(String(describing: copy) == String(describing: repo))
    }
}

struct AdultContentTests {
    @Test(arguments: [
        "18+", "18 + only", "AI girlfriend | 18+ chat", "Chat with anyone! 18+", "A streaming site. 18+. Try it",
        "Pictures (18+)", "Images [18+]", "Contains 18+ content", "for 18+ adults", "NSFW filter", "hentai viewer",
        "porn blocker", "Pornography detector", "adult only", "Adults-only game",
    ])
    func recognized(text: String) { #expect(Repo.mentionsAdultContent(text)) }

    @Test(arguments: [
        "", "iOS 18+", "Node: 18+", "Node 18+ only", "Python 3.18+", "Requires macOS 18+ and Xcode", "118+ icons",
        "18 plus", "version 18", "adult dataset", "education for adults", "popcorn",
    ])
    func ignored(text: String) { #expect(!Repo.mentionsAdultContent(text)) }

    @Test func looksAtNameDescriptionAndTopics() {
        #expect(Samples.repo(name: "nsfw-tool").isAdult)
        #expect(Samples.repo(description: "18+ pictures").isAdult)
        #expect(Samples.repo(topics: ["ai", "nsfw"]).isAdult)
        #expect(!Samples.repo(description: nil, topics: nil).isAdult)
        // Each part starts a new phrase, so a topic "18+" counts as well.
        #expect(Samples.repo(topics: ["18+"]).isAdult)
    }
}
