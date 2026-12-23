import Foundation

/// What to look for: the typed text and the chosen filters.
struct SearchQuery: Hashable {
    var text: String
    var filters = SearchFilters()

    /// The way GitHub expects it. The text may have at most 256 letters, the filters do not count.
    func parameter(now: Date = Date()) -> String {
        ([String(text.prefix(256))] + filters.qualifiers(now: now)).joined(separator: " ")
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
