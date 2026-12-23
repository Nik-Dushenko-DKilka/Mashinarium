import SwiftUI
import Testing
@testable import Mashinarium

@MainActor
struct DiscoverViewTests {
    init() { Sandbox.reset() }

    private func open(_ store: PopularStore, language: String = "en", onOpen: @escaping (Repo) -> Void = { _ in }) -> Screen {
        Screen(DiscoverView(store: store, onSearch: {}, onOpen: onOpen).environmentObject(SavedStore()), language: language)
    }

    @Test func showsProgressThenProjects() async {
        FakeGitHub.answer { Samples.fullPages($0).held }
        let screen = open(PopularStore())
        defer { screen.close() }
        await eventually("loading starts") { !FakeGitHub.requests.isEmpty }
        #expect(screen.element("Refresh")?.isEnabled == false)
        #expect(!screen.shows("No projects found") && !screen.shows("Updated"))
        FakeGitHub.releaseHeld()
        await screen.waitFor("project-1")
        #expect(screen.shows("Updated"))
        #expect(screen.element("Refresh")?.isEnabled == true)
    }

    @Test(arguments: [
        (FakeGitHub.Reply.offline, "Check your connection"), (.status(403), "request limit"), (.status(404), "Check your connection"),
    ])
    func explainsErrorsAndRecovers(reply: FakeGitHub.Reply, message: String) async {
        FakeGitHub.answer { _ in reply }
        let screen = open(PopularStore())
        defer { screen.close() }
        await screen.waitFor(message)
        #expect(!screen.shows("No projects found"), "an error is not an empty list")
        FakeGitHub.answer(Samples.fullPages)
        await screen.press("Refresh")
        await screen.waitFor("project-1")
        #expect(!screen.shows(message))
    }

    @Test func saysWhenNothingIsFound() async {
        FakeGitHub.answer { _ in .json(["items": [Any]()]) }
        let screen = open(PopularStore())
        defer { screen.close() }
        await screen.waitFor("No projects found")
    }

    @Test func loadsMoreOnlyAfterScrollingToTheEnd() async {
        FakeGitHub.answer(Samples.fullPages)
        let store = PopularStore()
        let screen = open(store)
        defer { screen.close() }
        await screen.waitFor("project-1")
        try? await Task.sleep(for: .milliseconds(300))
        #expect(FakeGitHub.requests.count == 1)
        await screen.scrollToEnd()
        await eventually("page 2 arrives") { store.page == 2 }
        try? await Task.sleep(for: .milliseconds(300))
        #expect(store.page == 2, "one scroll brings one page")
    }

    @Test(arguments: [(429, "request limit"), (500, "Check your connection")])
    func aFailedNextPageOffersARetry(status: Int, message: String) async {
        FakeGitHub.answer { $0.queryValue("page") == "1" ? Samples.fullPages($0) : .status(status) }
        let store = PopularStore()
        let screen = open(store)
        defer { screen.close() }
        await screen.waitFor("project-1")
        await screen.scrollToEnd()
        await screen.waitFor(message)
        #expect(FakeGitHub.requests.count == 2, "no retries by itself")
        FakeGitHub.answer(Samples.fullPages)
        await screen.press("Try again")
        await eventually("page 2 arrives") { store.page == 2 }
    }

    @Test func aFinishedListSaysSo() async {
        FakeGitHub.answer { _ in Samples.page(1...3) }
        let screen = open(PopularStore())
        defer { screen.close() }
        await screen.waitFor("project-3")
        await screen.scrollToEnd()
        #expect(FakeGitHub.requests.count == 1)
        #expect(screen.shows("you've seen everything"))
        #expect(!screen.elements.contains { $0.role == "AXProgressIndicator" })
    }

    @Test func opensTheChosenProject() async {
        FakeGitHub.answer(Samples.fullPages)
        var opened: [Int] = []
        let screen = open(PopularStore()) { opened.append($0.id) }
        defer { screen.close() }
        await screen.press("project-4,")
        #expect(opened == [4])
    }

    @Test func speaksUkrainian() async {
        FakeGitHub.answer(Samples.fullPages)
        let screen = open(PopularStore(), language: "uk")
        defer { screen.close() }
        await screen.waitFor("Популярне на GitHub")
        await screen.waitFor("Оновлено")
        #expect(screen.shows("Нові проєкти за останні 7 днів") && !screen.shows("Popular"))
    }

    @Test func aTallWindowIsFilledWithoutScrolling() async {
        FakeGitHub.answer { (Int($0.queryValue("page") ?? "") ?? 0) < 4 ? Samples.fullPages($0) : Samples.page(28...30) }
        let store = PopularStore()
        let screen = Screen(DiscoverView(store: store, onSearch: {}) { _ in }.environmentObject(SavedStore()), height: 4000)
        defer { screen.close() }
        await eventually("all pages fit and load one after another") { store.repos.count == 30 }
    }
}
