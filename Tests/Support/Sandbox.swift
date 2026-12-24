import Foundation
import Testing
@testable import Mashinarium

/// The app's files inside the throwaway home folder.
enum Sandbox {
    static let caches = URL.cachesDirectory.appending(path: "Mashinarium")
    static let support = URL.applicationSupportDirectory.appending(path: "Mashinarium")
    static let savedFile = support.appending(path: "saved.json")

    /// Every test starts like the first launch of the app.
    static func reset() {
        FakeGitHub.reset()
        for folder in [caches, support] { try? FileManager.default.removeItem(at: folder) }
    }

    static func cachePopular(_ repos: [Repo], minutesAgo: Double) {
        DiskCache<[Repo]>(name: "popular").save(.init(date: Date().addingTimeInterval(-minutesAgo * 60), value: repos))
    }

    static func files(in folder: URL) -> [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []).sorted()
    }
}

/// Waits until something becomes true; fails the test when it does not.
@MainActor
func eventually(
    _ what: Comment, within seconds: Double = 3, at location: SourceLocation = #_sourceLocation,
    _ condition: () -> Bool
) async {
    let deadline = Date().addingTimeInterval(seconds)
    while !condition() {
        if Date() > deadline { Issue.record(what, sourceLocation: location); return }
        try? await Task.sleep(for: .milliseconds(10))
    }
}

/// Gives unwanted work a chance to happen before a test checks that it did not.
func settle() async { try? await Task.sleep(for: .milliseconds(60)) }
