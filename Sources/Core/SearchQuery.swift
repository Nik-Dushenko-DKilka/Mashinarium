import Foundation

/// What to look for: the typed text, the chosen filters and the order of the results.
struct SearchQuery: Hashable {
    var text: String
    var filters = SearchFilters()
    var order = SearchOrder()

    /// The way GitHub expects it. The text may have at most 256 letters, the filters do not count.
    func parameter(now: Date = Date()) -> String {
        let words = text.prefix(256).split(whereSeparator: \.isWhitespace).map { Self.qualifier(String($0)) ?? String($0) }
        return (words + filters.qualifiers(now: now)).joined(separator: " ")
    }

    /// "#cli" means a topic and "@alice" an author; anything else is searched as it is.
    private static func qualifier(_ word: String) -> String? {
        guard let name = word.wholeMatch(of: #/[#@]([A-Za-z0-9][A-Za-z0-9_-]*)/#)?.1 else { return nil }
        return word.hasPrefix("#") ? "topic:\(name.lowercased())" : "user:\(name)"
    }
}

struct SearchOrder: Hashable {
    /// Everything GitHub can sort by; the creation date is not among it.
    enum Field: String, CaseIterable {
        case stars, forks, updated
    }

    /// Without a field the best matches come first.
    var field: Field?
    var isAscending = false

    var parameters: [String: String] {
        guard let field else { return [:] }
        return ["sort": field.rawValue, "order": isAscending ? "asc" : "desc"]
    }
}

struct SearchFilters: Hashable {
    enum Period: Int, CaseIterable {
        case week = 7
        case month = 30
        case year = 365
    }

    static let languages = [
        "C", "C++", "C#", "Dart", "Go", "HTML", "Java", "JavaScript", "Kotlin", "PHP", "Python", "Ruby", "Rust", "Shell",
        "Swift", "TypeScript",
    ]
    static let starSteps = [10, 100, 1000, 10_000]

    var language: String?
    var minStars: Int?
    /// How long ago the project was created at most.
    var period: Period?

    var isEmpty: Bool { self == SearchFilters() }

    fileprivate func qualifiers(now: Date) -> [String] {
        [
            language.map { "language:\"\($0)\"" },
            minStars.map { "stars:>=\($0)" },
            period.map { GitHubClient.createdWithin(days: $0.rawValue, now: now) },
        ].compactMap { $0 }
    }
}
