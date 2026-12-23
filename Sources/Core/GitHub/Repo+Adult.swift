import Foundation

extension Repo {
    /// Whether the author marks the project as adult. GitHub has no such flag, so the words decide.
    var isAdult: Bool {
        Self.mentionsAdultContent(([name, description ?? ""] + (topics ?? [])).joined(separator: " | "))
    }

    static func mentionsAdultContent(_ text: String) -> Bool {
        // "18+" counts only at the start of a phrase: "iOS 18+", "Node: 18+" and "3.18+" are versions.
        text.contains(#/(^|[!?|(\[–—]\s*|\.\s+)18\s?\+/#)
            || text.contains(#/(?i)\b18\s?\+\s*(content|adult)/#)
            || text.contains(#/(?i)\b(nsfw|hentai|porn\w*|adults?[\s-]only)\b/#)
    }
}
