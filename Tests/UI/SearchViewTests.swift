import AppKit
import SwiftUI
import Testing
@testable import Mashinarium

@MainActor
struct SearchViewTests {
    init() {
        Sandbox.reset()
        FakeGitHub.answer(Samples.fullPages)
    }

    private func open(_ store: SearchStore, language: String = "en", onOpen: @escaping (Repo) -> Void = { _ in }) -> Screen {
        Screen(SearchView(store: store, onOpen: onOpen).environmentObject(SavedStore()), language: language)
    }

    @Test func theFieldInDiscoverLeadsToSearch() async throws {
        let screen = Screen(RootView())
        defer { screen.close() }
        await screen.waitFor("project-1")
        #expect(screen.element("Discover")?.isSelected == true)
        try await screen.click("Search by name")
        await screen.waitFor("For example")
        #expect(screen.element("Discover")?.isSelected == false)
    }

    @Test(arguments: ["Search by name", "Search"])
    func theFieldIsReadyForTyping(entrance: String) async {
        let screen = Screen(RootView())
        defer { screen.close() }
        await screen.waitFor("project-1")
        await screen.press(entrance)
        await eventually("the field takes the keyboard") { screen.window.firstResponder is NSTextView }
    }

    @Test func aTopicOnAProjectPageLeadsToItsSearch() async throws {
        FakeGitHub.answer { url in
            url.queryValue("q") == "topic:cli" ? Samples.page(21...23) : Samples.fullPages(url)
        }
        let screen = Screen(RootView())
        defer { screen.close() }
        await screen.press("project-4,")
        await screen.press("#cli")
        await screen.waitFor("project-21")
        #expect(screen.elements.contains { $0.text == "Search" && $0.isSelected })
        // The same from a project found by the search itself.
        await screen.press("project-22,")
        await screen.press("#cli")
        await screen.waitFor("project-21")
        #expect(FakeGitHub.requests(to: "/search/repositories").count == 2, "the second time comes from memory")
    }

    @Test func typingSearchesAndClearingStartsOver() async throws {
        let store = SearchStore(delay: .zero)
        var opened: [Int] = []
        let screen = open(store) { opened.append($0.id) }
        defer { screen.close() }
        await screen.waitFor("For example")
        #expect(screen.button("Clear") == nil)

        await eventually("the field is ready") { textField(in: screen.window.contentView!) != nil }
        let field = try #require(textField(in: screen.window.contentView!))
        field.stringValue = "note"
        field.delegate?.controlTextDidChange?(Notification(name: NSControl.textDidChangeNotification, object: field))
        await screen.waitFor("project-1")
        #expect(FakeGitHub.requests.first?.url?.queryValue("q") == "note")
        await screen.press("project-4,")
        #expect(opened == [4])

        await screen.press("Clear")
        await screen.waitUntilGone("project-1")
        await screen.press("note")
        await screen.waitFor("project-1")

        await screen.press("Clear")
        await screen.press("Clear recent searches")
        await screen.waitFor("For example")
        #expect(store.text.isEmpty && !screen.shows("project-1"))
    }

    @Test(arguments: [("en", "nobody has thought of this yet"), ("uk", "Упс, на жаль, ще ніхто не здогадався до цього")])
    func saysWhenNothingIsFound(language: String, message: String) async {
        FakeGitHub.answer { _ in .json(["items": [Any]()]) }
        let store = SearchStore(delay: .zero)
        let screen = open(store, language: language)
        defer { screen.close() }
        store.text = "qwerty"
        await screen.waitFor(message)
        #expect(!screen.shows("все переглянули") && !screen.shows("seen everything"))
    }

    @Test(arguments: [("en", "Unfortunately, you've seen everything"), ("uk", "На жаль, ви все переглянули")])
    func loadsMoreOnScrollingAndSaysWhenItEnds(language: String, message: String) async {
        FakeGitHub.answer { $0.queryValue("page") == "1" ? Samples.page(1...9) : Samples.page(10...12) }
        let store = SearchStore(delay: .zero)
        let screen = open(store, language: language)
        defer { screen.close() }
        store.text = "note"
        await screen.waitFor("project-1")
        try? await Task.sleep(for: .milliseconds(300))
        #expect(FakeGitHub.requests.count == 1 && !screen.shows(message))
        await screen.scrollToEnd()
        await eventually("page 2 arrives") { store.results?.page == 2 }
        await screen.scrollToEnd()
        await screen.waitFor(message)
    }

    @Test func aPageInterruptedByTypingIsAskedForAgain() async {
        FakeGitHub.answer { $0.queryValue("page") == "1" ? Samples.page(1...9) : Samples.page(10...12).held }
        let store = SearchStore(delay: .milliseconds(200))
        let screen = open(store)
        defer { screen.close() }
        store.text = "note"
        await screen.waitFor("project-1")
        await screen.scrollToEnd()
        await eventually("page 2 is requested") { FakeGitHub.requests.count == 2 }
        store.text = "notes"
        try? await Task.sleep(for: .milliseconds(60))
        store.text = "note"
        await eventually("page 2 is requested again") { FakeGitHub.requests.count == 3 }
        FakeGitHub.releaseHeld()
        await eventually("page 2 arrives") { store.results?.page == 2 }
    }

    @Test(arguments: [
        ("en", ["Language", "Stars", "Created"], ["Rust", "1,000+ stars", "Past month"]),
        ("uk", ["Мова", "Зірки", "Створено"], ["Rust", "Від 1,000 зірок", "За останній місяць"]),
    ])
    func filtersShowTheirChoice(language: String, names: [String], choices: [String]) async {
        let store = SearchStore(delay: .zero)
        let screen = open(store, language: language)
        defer { screen.close() }
        for name in names { await screen.waitFor(name) }
        store.filters = SearchFilters(language: "Rust", minStars: 1000, period: .month)
        for choice in choices { await screen.waitFor(choice) }
        #expect(!names.contains { screen.shows($0) })
        await screen.press(language == "en" ? "Clear filters" : "Скинути фільтри")
        await screen.waitFor(names[0])
        #expect(store.filters.isEmpty)
    }

    @Test func theArrowReversesTheOrder() async {
        let store = SearchStore(delay: .zero)
        let screen = open(store)
        defer { screen.close() }
        await screen.waitFor("Sort")
        #expect(!screen.shows("scending"), "the best matches cannot be reversed")
        for (field, name) in zip(SearchOrder.Field.allCases, ["By stars", "By forks", "By last update"]) {
            store.order.field = field
            await screen.waitFor(name)
        }
        await screen.press("Descending")
        #expect(store.order.isAscending)
        await screen.press("Ascending")
        #expect(!store.order.isAscending)
    }

    @Test func anEmptyFilteredAnswerOffersToDropTheFilters() async {
        FakeGitHub.answer { url in
            url.queryValue("q") == "note" ? Samples.page(1...3) : .json(["items": [Any]()])
        }
        let store = SearchStore(delay: .zero)
        store.filters.minStars = 10_000
        let screen = open(store)
        defer { screen.close() }
        store.text = "note"
        await screen.press("Search without filters")
        await screen.waitFor("project-1")
    }

    @Test func explainsAnErrorAndTriesAgain() async {
        FakeGitHub.answer { _ in .status(403) }
        let store = SearchStore(delay: .zero)
        let screen = open(store)
        defer { screen.close() }
        store.text = "note"
        await screen.waitFor("request limit")
        #expect(!screen.shows("nobody has thought"), "an error is not an empty answer")
        FakeGitHub.answer(Samples.fullPages)
        await screen.press("Try again")
        await screen.waitFor("project-1")
    }

    private func textField(in view: NSView) -> NSTextField? {
        (view as? NSTextField) ?? view.subviews.lazy.compactMap { textField(in: $0) }.first
    }
}
