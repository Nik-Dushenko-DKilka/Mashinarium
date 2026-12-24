import SwiftUI
import Testing
@testable import Mashinarium

@MainActor
struct ProjectViewTests {
    init() {
        Sandbox.reset()
        FakeGitHub.answer(Samples.project)
    }

    private func open(_ repo: Repo, width: CGFloat = 1000, language: String = "en", onClose: @escaping () -> Void = {}) -> Screen {
        Screen(
            ProjectView(repo: repo, onSearch: { _ in }, onClose: onClose).environmentObject(SavedStore()), width: width, height: 2000,
            language: language)
    }

    /// Usual answers, except for the given path ending.
    private func answer(_ ending: String, _ reply: FakeGitHub.Reply) {
        FakeGitHub.answer { $0.path().hasSuffix(ending) ? reply : Samples.project($0) }
    }

    @Test func showsEverythingAboutTheProject() async {
        let screen = open(
            Samples.repo(
                name: "toolbox", description: "Does things", homepage: "https://example.com/page",
                topics: (1...9).map { "topic\($0)" }))
        defer { screen.close() }
        await screen.waitFor("Contributors")
        for text in [
            "toolbox", "alice", "Does things", "#topic8", "1,234", "Stars", "56", "Forks", "42", "Watching", "Open issues",
            "About", "This tool turns long recordings", "Key points", "Fast", "Finishes an hour", "Requirements",
            "You will need Python 3.12",
            "Images", "Details", "Author", "Website", "example.com", "License", "MIT License", "Created", "June 15, 2025",
            "Latest release", "v1.2, Jun 15, 2025", "Languages", "Swift", "75%", "25%", "person-1", "Commits: 99", "3",
        ] { #expect(screen.shows(text), "\(text)") }
        #expect(!screen.shows("#topic9") && !screen.shows("archived") && !screen.shows("Try again"))
    }

    @Test func showsWhatIsKnownBeforeTheAnswersArrive() async {
        FakeGitHub.answer { Samples.project($0).held }
        let screen = open(Samples.repo(description: nil))
        defer { screen.close() }
        await eventually("loading starts") { FakeGitHub.requests.count == 5 }
        #expect(screen.shows("1,234") && screen.shows("–"))
        for text in ["No description", "Latest release", "Contributors", "Languages"] { #expect(!screen.shows(text), "\(text)") }
        FakeGitHub.releaseHeld()
        await screen.waitFor("Contributors")
        #expect(!screen.shows("–"))
    }

    @Test func emptyPartsStayHidden() async {
        FakeGitHub.answer { url in
            if url.path().hasSuffix("/contributors") { return .status(204) }
            if url.path().hasSuffix("/languages") { return .json([String: Int]()) }
            return url.path().hasPrefix("/repos/alice/project-1") && url.path().components(separatedBy: "/").count == 4
                ? Samples.project(url) : .status(404)
        }
        let screen = open(Samples.repo(description: nil, license: nil, topics: [], archived: true))
        defer { screen.close() }
        await screen.waitFor("None yet")
        for text in ["No description from the author yet.", "Not specified", "archived"] { #expect(screen.shows(text), "\(text)") }
        for text in ["Contributors", "Languages", "Key points", "Requirements", "Images", "Website", "#"] {
            #expect(!screen.shows(text), "\(text)")
        }
    }

    @Test(arguments: [nil, "NOASSERTION"])
    func unusualLicensesAreCustom(id: String?) async {
        let screen = open(Samples.repo(license: .init(name: "Other", spdxId: id)))
        defer { screen.close() }
        await screen.waitFor("Custom")
        #expect(!screen.shows("Other"))
    }

    @Test func aReleaseMayHaveNoDate() async {
        answer("/releases/latest", .json(["tag_name": "v9", "published_at": NSNull()]))
        let screen = open(Samples.repo())
        defer { screen.close() }
        await screen.waitFor("v9")
        #expect(!screen.shows("v9,"))
    }

    @Test func manyContributorsAreCountedAsHundredPlus() async {
        answer("/contributors", .json((1...100).map { Samples.personJSON($0) }))
        let screen = open(Samples.repo())
        defer { screen.close() }
        await screen.waitFor("100+")
        #expect(screen.shows("person-8") && !screen.shows("person-9"))
    }

    @Test(arguments: [(403, "request limit"), (500, "Some project details couldn't be loaded.")])
    func errorsOfferARetry(status: Int, message: String) async {
        answer("/languages", .status(status))
        let screen = open(Samples.repo())
        defer { screen.close() }
        await screen.waitFor(message)
        #expect(screen.shows("1,234"), "the known part stays")
        FakeGitHub.answer(Samples.project)
        await screen.press("Try again")
        await screen.waitFor("Contributors")
        #expect(!screen.shows(message))
    }

    @Test func buttonsAndLinksLeadToTheRightPlaces() async {
        var closed = 0
        let screen = open(Samples.repo(homepage: "https://example.com/page")) { closed += 1 }
        defer { screen.close() }
        await screen.waitFor("Contributors")
        await screen.press("Open on GitHub")
        await screen.press("alice")
        await screen.press("example.com")
        await screen.press("person-2")
        #expect(
            screen.openedLinks.map(\.absoluteString)
                == [
                    "https://github.com/alice/project-1", "https://github.com/alice", "https://example.com/page",
                    "https://github.com/person-2",
                ])
        await screen.press("Back to list")
        #expect(closed == 1)
    }

    @Test func detailsMoveBelowInANarrowWindow() async throws {
        for (width, isBeside) in [(1000.0, true), (720.0, true), (700.0, false)] {
            let screen = open(Samples.repo(), width: width)
            await screen.waitFor("Contributors")
            let about = try #require(screen.element("About")).frame, details = try #require(screen.element("Details")).frame
            #expect((details.minX > about.minX + 100) == isBeside, "\(width)")
            screen.close()
        }
    }

    @Test func screenshotsAreLoadedAndShown() async throws {
        let image = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: 40, pixelsHigh: 20, bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        let png = try #require(image.representation(using: .png, properties: [:]))
        for (name, reply, height) in [("good", FakeGitHub.Reply(body: png), 300...340), ("broken", .status(404), 0...10)] {
            FakeGitHub.answer { _ in reply }
            let url = URL(string: "https://raw.githubusercontent.com/a/\(name).png")!
            let view = NSHostingView(rootView: ProjectScreenshots(urls: [url]).frame(width: 680))
            let screen = Screen(hosting: view)
            #expect(view.fittingSize.height == 200, "space is kept while loading")
            await eventually("\(name) picture settles") { height.contains(Int(view.fittingSize.height)) }
            #expect(FakeGitHub.allURLs.contains(url.absoluteString))
            screen.close()
        }
    }

    @Test func speaksUkrainian() async {
        let screen = open(Samples.repo(), language: "uk")
        defer { screen.close() }
        await screen.waitFor("Мови")
        #expect(screen.shows("Автор") && !screen.shows("Languages") && !screen.shows("project."))
    }

    @Test func escapeGoesBack() async {
        var closed = 0
        let screen = open(Samples.repo()) { closed += 1 }
        defer { screen.close() }
        await screen.waitFor("Contributors")
        await screen.pressEscape()
        #expect(closed == 1)
    }

    /// VoiceOver should read a number together with its name, find the headings and skip decoration.
    @Test func makesSenseWhenReadAloud() async {
        let screen = open(Samples.repo())
        defer { screen.close() }
        await screen.waitFor("Contributors")
        #expect(screen.texts.contains { $0.contains("1,234") && $0.contains("Stars") })
        #expect(screen.texts.contains { $0.contains("Swift") && $0.contains("75%") })
        #expect(screen.elements.filter { $0.role == "AXHeading" }.map(\.text).contains("Details"))
        #expect(!screen.elements.contains { $0.role == "AXImage" })
        for name in ["Back to list", "Save", "Open on GitHub"] { #expect(screen.button(name)?.help == name) }
    }
}
