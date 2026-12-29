import SwiftUI
import Testing
@testable import Mashinarium

@MainActor
struct TileTests {
    private let saved: SavedStore
    init() {
        Sandbox.reset()
        saved = SavedStore()
    }

    private func show(_ repos: Repo..., width: CGFloat = 1000, onOpen: @escaping (Repo) -> Void = { _ in }) -> Screen {
        Screen(RepoGrid(repos: repos, onOpen: onOpen).environmentObject(saved), width: width, height: 700)
    }

    @Test func showsTheProjectAtAGlance() async throws {
        let screen = show(Samples.repo(name: "toolbox", description: "Does things", stars: 12345))
        defer { screen.close() }
        await screen.waitFor("toolbox")
        let tile = try #require(screen.element("toolbox"))
        for text in ["alice, Swift", "Does things", "12,345"] { #expect(tile.text.contains(text)) }
        #expect(tile.help == "Does things")
        #expect(!screen.shows("Adult content"))
        await eventually("the picture is requested twice as sharp") { FakeGitHub.allURLs == ["https://pictures.test/alice?s=80"] }
    }

    @Test func missingTextsLeaveNoTraces() async throws {
        let screen = show(Samples.repo(name: "bare", description: nil, language: nil))
        defer { screen.close() }
        await screen.waitFor("bare")
        let tile = try #require(screen.element("bare"))
        #expect(tile.text.contains("alice") && !tile.text.contains("alice, Swift") && !tile.text.contains("nil"))
        #expect(tile.help == "bare")
    }

    @Test func adultProjectsHaveABadge() async {
        let screen = show(Samples.repo(name: "nsfw-app"))
        defer { screen.close() }
        await screen.waitFor("Adult content")
    }

    @Test func theRunButtonAppearsOnlyUnderThePointer() async throws {
        let screen = show(Samples.repo(1), Samples.repo(2))
        defer { screen.close() }
        await screen.waitFor("project-1")
        #expect(!screen.shows("Install and run"))
        try await screen.hover("project-1,")
        #expect(screen.elements.filter { $0.text == "Install and run" }.count == 1)
        try await screen.moveAway()
        #expect(!screen.shows("Install and run"))
    }

    @Test func theRunButtonDoesNotOpenTheProject() async throws {
        var opened = 0
        let screen = show(Samples.repo()) { _ in opened += 1 }
        defer { screen.close() }
        await screen.waitFor("project-1")
        try await screen.hover("project-1,")
        try await screen.hover("Install and run")
        #expect(screen.shows("Install and run"), "it stays while the pointer is on it")
        try await screen.click("Install and run")
        #expect(opened == 0)
        try await screen.click("project-1,")
        #expect(opened == 1)
    }

    @Test func theBookmarkSavesWithoutOpening() async throws {
        var opened = 0
        let screen = show(Samples.repo()) { _ in opened += 1 }
        defer { screen.close() }
        await screen.waitFor("Save")
        try await screen.hover("Save")
        try await screen.click("Save")
        await screen.waitFor("Remove from saved")
        #expect(saved.repos.count == 1 && opened == 0)
        try await screen.click("Remove from saved")
        await screen.waitUntilGone("Remove from saved")
        #expect(saved.repos.isEmpty)
    }

    @Test(arguments: [(1000.0, 3), (700.0, 2), (400.0, 1)])
    func columnsFollowTheWidth(width: Double, columns: Int) async {
        let repos = (1...3).map { Samples.repo($0, description: $0 == 1 ? nil : String(repeating: "Long text ", count: 80)) }
        let screen = show(repos[0], repos[1], repos[2], width: width)
        defer { screen.close() }
        await screen.waitFor("project-3")
        let frames = (1...3).compactMap { screen.element("project-\($0),")?.frame }
        #expect(Set(frames.map { $0.minX.rounded() }).count == columns)
        #expect(Set(frames.map { $0.height.rounded() }) == [218] && Set(frames.map { $0.width.rounded() }).count == 1)
    }

    @Test func savedShowsProjectsOrAHint() async {
        let screen = Screen(SavedView { _ in }.environmentObject(saved))
        defer { screen.close() }
        await screen.waitFor("Use the bookmark next to a project")
        saved.toggle(Samples.repo(5))
        await screen.waitFor("project-5")
        #expect(!screen.shows("No saved projects yet"))
    }

    @Test func menuRowsAndButtonsReactToThePointer() async throws {
        var chosen = SidebarItem.discover
        let screen = Screen(
            Sidebar(
                selection: Binding {
                    chosen
                } set: {
                    chosen = $0
                }), width: 260)
        defer { screen.close() }
        await screen.waitFor("Search")
        let before = screen.picture().tiffRepresentation
        try await screen.hover("Search")
        let onRow = screen.picture().tiffRepresentation
        #expect(onRow != before)
        try await screen.hover("Settings")
        #expect(screen.picture().tiffRepresentation != onRow)
        try await screen.moveAway()
        #expect(screen.picture().tiffRepresentation == before)
        try await screen.click("Search")
        #expect(chosen == .search)
        await screen.press("Settings")  // no settings yet, but it must not break anything
    }

    @Test func activeButtonsLookDifferent() async throws {
        func picture(_ view: some View) async -> Data? {
            let screen = Screen(view, width: 40, height: 40)
            defer { screen.close() }
            await screen.waitFor("Save")
            return screen.picture().tiffRepresentation
        }
        let usual = await picture(IconButton(icon: "bookmark", title: "saved.add") {})
        #expect(await picture(IconButton(icon: "bookmark", title: "saved.add", isActive: false) {}) == usual)
        #expect(await picture(IconButton(icon: "bookmark", title: "saved.add", isActive: true) {}) != usual)
    }
}
