import AppKit
import SwiftUI
import Testing
@testable import Mashinarium

/// The whole window, used from the outside.
@MainActor
struct NavigationTests {
    init() {
        Sandbox.reset()
        FakeGitHub.answer(Samples.fullPages)
    }

    @Test func theAppStartsWithPopularProjects() async throws {
        let screen = Screen(hosting: Unmanaged<NSView>.fromOpaque(makeRootView()).takeRetainedValue())
        defer { screen.close() }
        await screen.waitFor("project-1")
        #expect(screen.button("Discover")?.isSelected == true && screen.button("Search")?.isSelected == false)
        for text in ["Popular on GitHub", "Saved", "User name", "Settings", "project-9"] { #expect(screen.shows(text)) }
        #expect((screen.window.contentView as? NSHostingView<RootView>)?.sizingOptions == [])

        for (found, expected) in zip(screen.color(x: 700, y: 10), [0x1A, 0x1B, 0x1C]) { #expect(abs(found - expected) <= 2) }
    }

    @Test func menuSwitchesSections() async {
        let screen = Screen(RootView())
        defer { screen.close() }
        await screen.waitFor("project-1")
        await screen.press("Saved")
        await screen.waitFor("No saved projects yet")
        #expect(screen.button("Saved")?.isSelected == true && !screen.shows("Popular on GitHub"))
        await screen.press("Search")
        await screen.waitUntilGone("No saved projects yet")
        await screen.press("Discover")
        await screen.waitFor("project-1")
        #expect(FakeGitHub.requests.count == 1, "coming back costs no request")
    }

    @Test func aProjectOpensAndClosesInsideTheApp() async {
        let screen = Screen(RootView())
        defer { screen.close() }
        await screen.press("project-2,")
        await screen.waitFor("Contributors")
        #expect(screen.shows("Back to list") && !screen.shows("Popular on GitHub"))
        #expect(screen.openedLinks.isEmpty)
        await screen.press("Back to list")
        await screen.waitFor("Popular on GitHub")
        #expect(!screen.shows("Back to list"))
    }

    @Test func everySectionRemembersItsOwnProject() async {
        SavedStore().toggle(Samples.repo(77, name: "kept"))
        let screen = Screen(RootView())
        defer { screen.close() }
        await screen.press("project-1,")
        await screen.waitFor("Back to list")
        await screen.press("Saved")
        await screen.waitFor("kept")
        #expect(!screen.shows("Back to list"))
        await screen.press("Discover")
        await screen.waitFor("Back to list")
    }

    @Test func aProjectSavedOnItsPageAppearsInSaved() async {
        let screen = Screen(RootView())
        defer { screen.close() }
        await screen.press("project-3,")
        await screen.waitFor("Back to list")
        await screen.press("Save")
        await screen.waitFor("Remove from saved")
        #expect(SavedStore().repos.map(\.id) == [3])
        await screen.press("Saved")
        await screen.waitFor("project-3")
        await screen.press("Remove from saved")
        await screen.waitFor("No saved projects yet")
    }

    @Test func theListIsVisibleAndHidesUnderAProject() async {
        let screen = Screen(RootView())
        defer { screen.close() }
        await screen.waitFor("project-1")
        let tile = screen.color(x: 300, y: 300), background = screen.color(x: 700, y: 10)
        #expect(tile != background)
        await screen.press("project-1,")
        await screen.waitFor("Back to list")
        #expect(screen.color(x: 300, y: 300) == background)
    }
}
