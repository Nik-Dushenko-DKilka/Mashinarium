import Foundation
import Testing
@testable import Mashinarium

@MainActor
struct PopularStoreTests {
    init() {
        Sandbox.reset()
        FakeGitHub.answer(Samples.fullPages)
    }

    private func repos(_ ids: ClosedRange<Int>) -> [Repo] { ids.map { Samples.repo($0) } }

    private func loadedStore() async -> PopularStore {
        let store = PopularStore()
        await store.refresh()
        return store
    }

    // MARK: First page

    @Test func startsEmptyAndQuiet() async {
        let store = PopularStore()
        await settle()
        #expect(store.repos.isEmpty && store.page == 0 && !store.hasMore && store.updatedAt == nil && store.error == nil)
        #expect(FakeGitHub.requests.isEmpty)
    }

    @Test func loadsTheFirstNine() async throws {
        let store = await loadedStore()
        #expect(store.repos.map(\.id) == Array(1...9))
        #expect(store.page == 1 && store.hasMore && !store.isLoading && store.error == nil)
        #expect(abs(try #require(store.updatedAt).timeIntervalSinceNow) < 5)
        #expect(FakeGitHub.requests.count == 1)
        let request = try #require(FakeGitHub.requests.first?.url)
        #expect(request.queryValue("per_page") == "9")
        let weekAgo = Date().addingTimeInterval(-7 * 24 * 60 * 60).formatted(.iso8601.year().month().day())
        #expect(request.queryValue("q") == "created:>=\(weekAgo)")
    }

    @Test func aShortFirstPageIsTheLast() async {
        FakeGitHub.answer { _ in Samples.page(1...4) }
        let store = await loadedStore()
        #expect(store.repos.count == 4 && !store.hasMore)
        store.loadMore()
        await settle()
        #expect(FakeGitHub.requests.count == 1)
    }

    // MARK: Cache

    @Test(arguments: [(29.9, 0), (30.1, 1)])
    func asksAgainOnlyAfterHalfAnHour(minutes: Double, requests: Int) async {
        Sandbox.cachePopular(repos(101...109), minutesAgo: minutes)
        let store = PopularStore()
        #expect(store.repos.map(\.id) == Array(101...109) && store.page == 1 && store.hasMore)
        await store.refreshIfStale()
        #expect(FakeGitHub.requests.count == requests)
        #expect(store.repos.first?.id == (requests == 0 ? 101 : 1))
    }

    @Test func ignoresACacheOfAnotherPageSize() {
        Sandbox.cachePopular(repos(1...12), minutesAgo: 1)
        #expect(PopularStore().repos.isEmpty)
    }

    @Test func theNextLaunchStartsWithTheLoadedPage() async {
        _ = await loadedStore()
        let store = PopularStore()
        await store.refreshIfStale()
        #expect(store.repos.map(\.id) == Array(1...9))
        #expect(FakeGitHub.requests.count == 1)
    }

    // MARK: Refresh

    @Test func simultaneousRefreshesCostOneRequest() async {
        let store = PopularStore()
        async let first: Void = store.refresh()
        async let second: Void = store.refresh()
        _ = await (first, second)
        #expect(FakeGitHub.requests.count == 1)
    }

    @Test(arguments: [(FakeGitHub.Reply.offline, GitHubError.unavailable), (.status(403), .rateLimited), (.text("?"), .unavailable)])
    func aFailedRefreshKeepsTheListAndExplains(reply: FakeGitHub.Reply, expected: GitHubError) async {
        let store = await loadedStore()
        FakeGitHub.answer { _ in reply }
        await store.refresh()
        #expect(store.error == expected)
        #expect(store.repos.count == 9 && !store.isLoading)

        FakeGitHub.answer(Samples.fullPages)
        await store.refresh()
        #expect(store.error == nil)
    }

    @Test func leavingTheScreenIsNotAnError() async {
        FakeGitHub.answer { _ in Samples.page(1...9).held }
        let store = PopularStore()
        let task = Task { await store.refresh() }
        await eventually("the request starts") { !FakeGitHub.requests.isEmpty }
        #expect(store.isLoading)
        task.cancel()
        await task.value
        #expect(store.error == nil && !store.isLoading && store.repos.isEmpty)
    }

    // MARK: Next pages

    @Test func addsTheNextPageOnRequest() async {
        let store = await loadedStore()
        await settle()
        #expect(FakeGitHub.requests.count == 1, "nothing loads by itself")
        store.loadMore()
        await eventually("page 2 arrives") { store.page == 2 }
        #expect(store.repos.map(\.id) == Array(1...18) && store.hasMore)
        #expect(FakeGitHub.requests.last?.url?.queryValue("page") == "2")
        store.loadMore()
        await eventually("page 3 arrives") { store.page == 3 }
        #expect(store.repos.count == 27)
    }

    @Test func impatientScrollingCostsOneRequest() async {
        let store = await loadedStore()
        (1...5).forEach { _ in store.loadMore() }
        await eventually("page 2 arrives") { store.page == 2 }
        await settle()
        #expect(FakeGitHub.requests.count == 2 && store.page == 2)
    }

    @Test func skipsProjectsThatMovedBetweenPages() async {
        let store = await loadedStore()
        FakeGitHub.answer { _ in Samples.page(8...16) }
        store.loadMore()
        await eventually("page 2 arrives") { store.page == 2 }
        #expect(store.repos.map(\.id) == Array(1...16))
        #expect(store.hasMore, "the page itself was full")
    }

    @Test func stopsAfterAShortPage() async {
        let store = await loadedStore()
        FakeGitHub.answer { _ in Samples.page(10...12) }
        store.loadMore()
        await eventually("page 2 arrives") { store.page == 2 }
        #expect(!store.hasMore)
        store.loadMore()
        await settle()
        #expect(FakeGitHub.requests.count == 2)
    }

    @Test func aFailedPageCanBeRetried() async {
        let store = await loadedStore()
        FakeGitHub.answer { _ in .status(429) }
        store.loadMore()
        await eventually("the error shows") { store.moreError == .rateLimited }
        #expect(store.repos.count == 9 && store.page == 1 && store.hasMore && store.error == nil)

        FakeGitHub.answer { Samples.fullPages($0).held }
        store.loadMore()
        #expect(store.moreError == nil, "the message leaves as soon as the retry starts")
        await eventually("the retry starts") { FakeGitHub.requests.count == 3 }
        FakeGitHub.releaseHeld()
        await eventually("page 2 arrives") { store.page == 2 }
    }

    @Test func connectionErrorsOnTheNextPageAreExplained() async {
        let store = await loadedStore()
        FakeGitHub.answer { _ in .offline }
        store.loadMore()
        await eventually("the error shows") { store.moreError == .unavailable }
    }

    @Test func aRefreshDiscardsThePageStillOnItsWay() async {
        let store = await loadedStore()
        FakeGitHub.answer { $0.queryValue("page") == "2" ? Samples.page(10...18).held : Samples.page(201...209) }
        store.loadMore()
        await eventually("page 2 is requested") { FakeGitHub.requests.count == 2 }
        await store.refresh()
        FakeGitHub.releaseHeld()
        await settle()
        #expect(store.repos.map(\.id) == Array(201...209) && store.page == 1 && store.moreError == nil)

        FakeGitHub.answer { _ in Samples.page(210...218) }
        store.loadMore()
        await eventually("loading goes on") { store.repos.count == 18 }
    }

    @Test func aRefreshClearsTheNextPageError() async {
        let store = await loadedStore()
        FakeGitHub.answer { _ in .offline }
        store.loadMore()
        await eventually("the error shows") { store.moreError != nil }
        FakeGitHub.answer(Samples.fullPages)
        await store.refresh()
        #expect(store.moreError == nil)
    }

    @Test func nothingMoreLoadsDuringARefresh() async {
        let store = await loadedStore()
        FakeGitHub.answer { Samples.fullPages($0).held }
        let refresh = Task { await store.refresh() }
        await eventually("the refresh starts") { FakeGitHub.requests.count == 2 }
        store.loadMore()
        await settle()
        #expect(FakeGitHub.requests.count == 2)
        FakeGitHub.releaseHeld()
        await refresh.value
    }

    /// GitHub rejects anything past the first 1000 results; 111 pages of 9 make 999.
    @Test func stopsAtTheSearchLimitOfGitHub() async {
        let store = await loadedStore()
        while store.hasMore, store.page < 120 {
            let next = store.page + 1
            store.loadMore()
            await eventually("page \(next) arrives") { store.page == next }
            if store.page != next { break }
        }
        #expect(store.page == 111 && store.repos.count == 999)
    }
}
