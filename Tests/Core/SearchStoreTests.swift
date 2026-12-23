import Foundation
import Testing
@testable import Mashinarium

@MainActor
struct SearchStoreTests {
    init() {
        Sandbox.reset()
        FakeGitHub.answer(Samples.fullPages)
    }

    private var queries: [String?] { FakeGitHub.requests.map { $0.url?.queryValue("q") } }

    private func search(_ text: String) async -> SearchStore {
        let store = SearchStore(delay: .zero)
        store.text = text
        await eventually("results arrive") { store.results != nil && !store.isLoading }
        return store
    }

    // MARK: Typing

    @Test func waitsHalfASecondAfterTheLastLetter() async throws {
        let store = SearchStore()
        for text in ["n", "no", "not", "note"] {
            store.text = text
            try await Task.sleep(for: .milliseconds(150))
        }
        #expect(store.isLoading)
        try await Task.sleep(for: .milliseconds(200))
        #expect(FakeGitHub.requests.isEmpty, "350 ms after the last letter is too early")
        await eventually("the search starts") { !FakeGitHub.requests.isEmpty }
        await eventually("results arrive") { !store.isLoading }
        #expect(queries == ["note"])
    }

    @Test func asksForTheFirstNineBestMatches() async throws {
        let store = await search("  note app ")
        #expect(store.results?.repos.map(\.id) == Array(1...9) && store.results?.hasMore == true)
        let url = try #require(FakeGitHub.requests.first?.url)
        #expect(url.queryValue("q") == "note app" && url.queryValue("per_page") == "9" && url.queryValue("page") == "1")
        #expect(url.queryValue("sort") == nil)
    }

    @Test func plusSignsReachGitHub() async {
        _ = await search("c++")
        #expect(FakeGitHub.allURLs.first?.contains("q=c%2B%2B") == true)
    }

    @Test func longTextIsCutToWhatGitHubAccepts() async {
        _ = await search(String(repeating: "a", count: 300))
        #expect(queries.first??.count == 256)
    }

    @Test func spacesAloneSearchNothing() async {
        let store = SearchStore(delay: .zero)
        store.text = "   "
        await settle()
        #expect(FakeGitHub.requests.isEmpty && !store.isLoading && store.results == nil)
    }

    @Test func aTrailingSpaceIsNotANewSearch() async {
        let store = await search("note")
        store.text = "note "
        await settle()
        #expect(FakeGitHub.requests.count == 1 && !store.isLoading)
    }

    @Test func clearingStopsTheSearch() async {
        FakeGitHub.answer { Samples.fullPages($0).held }
        let store = SearchStore(delay: .zero)
        store.text = "note"
        await eventually("the request starts") { !FakeGitHub.requests.isEmpty }
        store.text = ""
        FakeGitHub.releaseHeld()
        await settle()
        #expect(store.results == nil && !store.isLoading && store.error == nil)
    }

    @Test func aSlowOldAnswerDoesNotReplaceTheNewOne() async {
        FakeGitHub.answer { $0.queryValue("q") == "old" ? Samples.page(1...9).held : Samples.page(21...29) }
        let store = SearchStore(delay: .zero)
        store.text = "old"
        await eventually("the old search starts") { !FakeGitHub.requests.isEmpty }
        store.text = "new"
        await eventually("the new answer arrives") { store.results?.query.text == "new" }
        FakeGitHub.releaseHeld()
        await settle()
        #expect(store.results?.query.text == "new" && store.results?.repos.first?.id == 21)
    }

    // MARK: Filters

    @Test func filtersReachGitHub() async {
        let store = SearchStore(delay: .zero)
        store.filters = SearchFilters(language: "C#", minStars: 100, period: .week)
        await settle()
        #expect(FakeGitHub.requests.isEmpty && !store.isLoading, "filters alone search nothing")
        store.text = "note"
        await eventually("results arrive") { store.results != nil }
        let weekAgo = Date().addingTimeInterval(-7 * 24 * 60 * 60).formatted(.iso8601.year().month().day())
        #expect(queries == ["note language:\"C#\" stars:>=100 created:>=\(weekAgo)"])
    }

    @Test(arguments: [(SearchFilters.Period.week, "2025-06-08"), (.month, "2025-05-16"), (.year, "2024-06-15")])
    func periodsCountBackFromToday(period: SearchFilters.Period, day: String) {
        let query = SearchQuery(text: "note", filters: .init(period: period))
        #expect(query.parameter(now: Samples.date) == "note created:>=\(day)")
    }

    @Test(arguments: [
        ("#CLI", "topic:cli"), ("@Alice", "user:Alice"), ("notes  #cli #mac-os @alice", "notes topic:cli topic:mac-os user:alice"),
        ("c# f@x", "c# f@x"), ("# @ #!", "# @ #!"),
    ])
    func topicsAndAuthorsAreRecognized(text: String, expected: String) {
        #expect(SearchQuery(text: text).parameter() == expected)
    }

    @Test func aTopicIsSearchedAtOnceAndWithoutOldFilters() async {
        let store = SearchStore(delay: .seconds(60))
        store.filters.language = "Go"
        store.search(for: "#cli")
        await eventually("results arrive") { store.results?.query.text == "#cli" }
        #expect(store.text == "#cli" && store.filters.isEmpty && queries == ["topic:cli"])
        store.search(for: "#cli")
        #expect(!store.isLoading, "the same topic again needs no request")
    }

    @Test func longTextLeavesTheFiltersWhole() {
        let query = SearchQuery(text: String(repeating: "a", count: 300), filters: .init(minStars: 10))
        #expect(query.parameter() == String(repeating: "a", count: 256) + " stars:>=10")
    }

    @Test func changingAFilterSearchesAgainAndComingBackIsFree() async {
        let store = await search("note")
        store.filters.language = "Go"
        #expect(store.isLoading && store.results?.query.filters.isEmpty == true, "the old list waits for the new one")
        await eventually("filtered results arrive") { store.results?.query.filters.language == "Go" }
        store.loadMore()
        await eventually("page 2 arrives") { store.results?.page == 2 }
        #expect(queries.last == "note language:\"Go\"", "the next page keeps the filter")
        store.filters = SearchFilters()
        #expect(store.results?.query.filters.isEmpty == true && !store.isLoading)
        await settle()
        #expect(FakeGitHub.requests.count == 3)
    }

    @Test func theOrderReachesGitHubOnEveryPage() async {
        let store = await search("note")
        store.order.field = .stars
        await eventually("sorted results arrive") { store.results?.query.order.field == .stars && !store.isLoading }
        store.order.isAscending = true
        await eventually("the reversed results arrive") { store.results?.query.order.isAscending == true && !store.isLoading }
        store.loadMore()
        await eventually("page 2 arrives") { store.results?.page == 2 }
        let sent = FakeGitHub.requests.compactMap(\.url).map { [$0.queryValue("sort"), $0.queryValue("order")] }
        #expect(sent == [[nil, nil], ["stars", "desc"], ["stars", "asc"], ["stars", "asc"]])
        #expect(SearchOrder.Field.allCases.map(\.rawValue) == ["stars", "forks", "updated"], "the names GitHub knows")
        store.search(for: "#cli")
        #expect(store.order == SearchOrder(), "a topic starts with the best matches")
        await eventually("the topic is searched") { !store.isLoading }
    }

    // MARK: Memory

    @Test func aRepeatedSearchCostsNothing() async {
        let store = await search("one")
        store.text = "two"
        await eventually("the second search ends") { store.results?.query.text == "two" }
        store.text = "one"
        #expect(store.results?.query.text == "one" && !store.isLoading, "at once")
        #expect(store.recent.items == ["one", "two"], "a repeated search is the latest again")
        await settle()
        #expect(queries == ["one", "two"])
    }

    @Test func onlyTheLastTwentySearchesAreRemembered() async {
        let store = await search("0")
        for index in 1...20 {
            store.text = "\(index)"
            await eventually("search \(index) ends") { store.results?.query.text == "\(index)" }
        }
        store.text = "1"
        #expect(!store.isLoading)
        store.text = "0"
        #expect(store.isLoading, "the oldest is forgotten")
        store.text = ""  // nothing may run on into the next test
    }

    @Test func successfulSearchesAreOfferedAgainAfterARestart() async {
        let store = await search("note")
        FakeGitHub.answer { _ in .json(["items": [Any]()]) }
        store.text = "qwerty"
        await eventually("the empty answer arrives") { store.results?.query.text == "qwerty" }
        #expect(SearchStore().recent.items == ["note"], "a search without results is not worth repeating")
        store.clearRecent()
        #expect(store.recent.items.isEmpty && SearchStore().recent.items.isEmpty)
    }

    // MARK: Pages

    @Test func addsPagesUntilTheLast() async {
        FakeGitHub.answer { $0.queryValue("page") == "1" ? Samples.page(1...9) : Samples.page(9...12) }
        let store = await search("note")
        (1...3).forEach { _ in store.loadMore() }
        await eventually("page 2 arrives") { store.results?.page == 2 }
        #expect(store.results?.repos.map(\.id) == Array(1...12), "a project on both pages shows once")
        #expect(store.results?.hasMore == false)
        store.loadMore()
        await settle()
        #expect(FakeGitHub.requests.count == 2)
    }

    @Test func aFailedPageKeepsTheListAndCanBeRetried() async {
        let store = await search("note")
        FakeGitHub.answer { _ in .status(403) }
        store.loadMore()
        await eventually("the error shows") { store.moreError == .rateLimited }
        #expect(store.results?.repos.count == 9 && store.error == nil)
        FakeGitHub.answer(Samples.fullPages)
        store.loadMore()
        await eventually("page 2 arrives") { store.results?.page == 2 }
        #expect(store.moreError == nil)
    }

    @Test func aNewSearchDropsThePageOnItsWay() async {
        let store = await search("old")
        FakeGitHub.answer { $0.queryValue("page") == "2" ? Samples.page(10...18).held : Samples.page(21...29) }
        store.loadMore()
        await eventually("page 2 is requested") { FakeGitHub.requests.count == 2 }
        store.text = "new"
        await eventually("the new answer arrives") { store.results?.query.text == "new" }
        FakeGitHub.releaseHeld()
        await settle()
        #expect(store.results?.repos.map(\.id) == Array(21...29))
    }

    @Test func aNewSearchClearsTheNextPageError() async {
        let store = await search("old")
        FakeGitHub.answer { $0.queryValue("page") == "2" ? .offline : Samples.page(21...29) }
        store.loadMore()
        await eventually("the error shows") { store.moreError != nil }
        store.text = "new"
        #expect(store.moreError == nil)
        await eventually("the new answer arrives") { store.results?.query.text == "new" }
    }

    // MARK: Errors

    @Test func aFailedSearchDoesNotLeaveTheOldListBehind() async {
        let store = await search("old")
        FakeGitHub.answer { _ in .offline }
        store.text = "new"
        await eventually("the error shows") { store.error == .unavailable }
        #expect(store.results == nil)
    }

    @Test func aQueryGitHubCannotReadFindsNothing() async {
        FakeGitHub.answer { _ in .status(422) }
        let store = await search("NOT")
        #expect(store.results?.repos.isEmpty == true && store.results?.hasMore == false && store.error == nil)
    }

    @Test(arguments: [(FakeGitHub.Reply.offline, GitHubError.unavailable), (.status(429), .rateLimited)])
    func aFailureIsExplainedAndRetried(reply: FakeGitHub.Reply, expected: GitHubError) async {
        FakeGitHub.answer { _ in reply }
        let store = SearchStore(delay: .zero)
        store.text = "note"
        await eventually("the error shows") { store.error == expected }
        #expect(!store.isLoading && store.results == nil)
        FakeGitHub.answer(Samples.fullPages)
        store.retry()
        #expect(store.error == nil && store.isLoading)
        await eventually("results arrive") { store.results?.query.text == "note" }
    }
}
