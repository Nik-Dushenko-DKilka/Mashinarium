import Foundation
import Testing
@testable import Mashinarium

@MainActor
struct ProjectStoreTests {
    private let repo = Samples.repo()
    init() {
        Sandbox.reset()
        FakeGitHub.answer(Samples.project)
    }

    private func cache(hoursAgo: Double) {
        DiskCache<ProjectDetails>(name: "project-1")
            .save(.init(date: Date().addingTimeInterval(-hoursAgo * 3600), value: Samples.details))
    }

    @Test func loadsOnceAndRemembers() async {
        let store = ProjectStore(repo: repo)
        #expect(store.details == nil && !store.isLoading)
        await store.load()
        #expect(store.details?.contributorsCount == 3 && store.error == nil && !store.isLoading)

        let reopened = ProjectStore(repo: repo)
        await reopened.load()
        #expect(reopened.details?.contributorsCount == 3)
        #expect(FakeGitHub.requests.count == 5, "the second visit needs no requests")
    }

    @Test(arguments: [(5.99, 0), (6.01, 5)])
    func asksAgainAfterSixHours(hours: Double, requests: Int) async {
        cache(hoursAgo: hours)
        let store = ProjectStore(repo: repo)
        await store.load()
        #expect(FakeGitHub.requests.count == requests)
        #expect(store.details?.contributorsCount == (requests == 0 ? 0 : 3))
    }

    @Test func projectsDoNotShareDetails() async {
        cache(hoursAgo: 1)
        await ProjectStore(repo: Samples.repo(2)).load()
        #expect(FakeGitHub.requests.count == 5)
    }

    @Test func remembersFiftyProjectsAndForgetsTheOldest() async throws {
        Sandbox.cachePopular([], minutesAgo: 600)
        for id in 1...50 {
            DiskCache<ProjectDetails>(name: "project-\(id)").save(.init(date: Date(), value: Samples.details))
            let file = Sandbox.caches.appending(path: "project-\(id).json")
            try FileManager.default.setAttributes([.modificationDate: Date().addingTimeInterval(Double(id - 100))], ofItemAtPath: file.path)
        }
        await ProjectStore(repo: Samples.repo(50)).load()  // already known: nothing is added or removed
        #expect(Sandbox.files(in: Sandbox.caches).count == 51)

        await ProjectStore(repo: Samples.repo(51)).load()
        let files = Set(Sandbox.files(in: Sandbox.caches))
        #expect(files == Set((2...51).map { "project-\($0).json" } + ["popular.json"]))
    }

    @Test func showsOldDetailsWhileLoadingNewOnes() async {
        cache(hoursAgo: 10)
        FakeGitHub.answer { Samples.project($0).held }
        let store = ProjectStore(repo: repo)
        let task = Task { await store.load() }
        await eventually("all requests start") { FakeGitHub.requests.count == 5 }
        #expect(store.isLoading && store.details?.watchersCount == 42 && store.details?.contributorsCount == 0)
        await store.load()  // a second call while loading changes nothing
        #expect(FakeGitHub.requests.count == 5)
        FakeGitHub.releaseHeld()
        await task.value
        #expect(store.details?.contributorsCount == 3 && !store.isLoading)
    }

    @Test(arguments: [(FakeGitHub.Reply.status(403), GitHubError.rateLimited), (.offline, .unavailable), (.text("?"), .unavailable)])
    func aFailureKeepsOldDetailsAndCanBeRetried(reply: FakeGitHub.Reply, expected: GitHubError) async {
        cache(hoursAgo: 10)
        FakeGitHub.answer { $0.path().hasSuffix("/languages") ? reply : Samples.project($0) }
        let store = ProjectStore(repo: repo)
        await store.load()
        #expect(store.error == expected && store.details != nil && !store.isLoading)

        FakeGitHub.answer(Samples.project)
        await store.load()
        #expect(store.error == nil && store.details?.contributorsCount == 3)
    }

    @Test func closingThePageIsNotAnError() async {
        FakeGitHub.answer { Samples.project($0).held }
        let store = ProjectStore(repo: repo)
        let task = Task { await store.load() }
        await eventually("the requests start") { !FakeGitHub.requests.isEmpty }
        task.cancel()
        await task.value
        #expect(store.error == nil && !store.isLoading && store.details == nil)
    }
}
