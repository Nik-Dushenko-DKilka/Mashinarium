import Testing
@testable import Mashinarium

struct RecentSearchesTests {
    init() { Sandbox.reset() }

    @Test(arguments: [
        (["go", "rust"], ["rust", "go"]),
        (["go", "rust", "go"], ["go", "rust"]),
        (["no", "note", "notes"], ["notes"]),
        (["go", "notes", "note", "no"], ["notes", "go"]),
        (["go", "rust", "golang", "go"], ["go", "golang", "rust"]),
        (["go", "go"], ["go"]),
    ])
    func keepsFinishedSearchesNewestFirst(typed: [String], expected: [String]) {
        var recent = RecentSearches()
        typed.forEach { recent.add($0) }
        #expect(recent.items == expected)
        #expect(RecentSearches().items == expected, "the next launch remembers them")
    }

    @Test func theOldestMakesRoom() {
        var recent = RecentSearches()
        ("a"..."j").letters.forEach { recent.add($0) }
        #expect(recent.items == ["j", "i", "h", "g", "f", "e", "d", "c"])
    }
}

private extension ClosedRange<String> {
    var letters: [String] { "abcdefghijklmnopqrstuvwxyz".map(String.init).filter(contains) }
}
