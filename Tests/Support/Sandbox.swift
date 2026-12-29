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

    /// Folders the app has made for work in progress.
    static func leftovers() -> Set<String> {
        Set(files(in: FileManager.default.temporaryDirectory).filter { $0.hasPrefix("mashinarium-") })
    }

    /// The screen tests run at the same time and share the folder, but whatever they put there also goes away.
    static func expectNoLeftovers(besides before: Set<String>, at location: SourceLocation = #_sourceLocation) async {
        let new = leftovers().subtracting(before)
        await eventually("the temporary files are deleted", within: 10, at: location) { new.isDisjoint(with: leftovers()) }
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
