import Foundation

/// The last successful searches, newest first, kept on this Mac only.
struct RecentSearches {
    static let limit = 8

    private(set) var items: [String]
    private let cache = DiskCache<[String]>(name: "searches")

    init() { items = cache.load()?.value ?? [] }

    mutating func add(_ text: String) {
        guard items.first != text else { return }
        if let latest = items.first, !items.contains(text) {
            // A pause while typing or deleting leaves half a word behind; only the longest version stays.
            if latest.hasPrefix(text) { return }
            if text.hasPrefix(latest) { items.removeFirst() }
        }
        items = Array(([text] + items.filter { $0 != text }).prefix(Self.limit))
        save()
    }

    mutating func clear() {
        items = []
        save()
    }

    private func save() { cache.save(.init(date: Date(), value: items)) }
}
