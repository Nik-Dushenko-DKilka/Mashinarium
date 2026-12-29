import SwiftUI
import Testing
@testable import Mashinarium

/// Installing and starting an app, the way a person does it.
@MainActor
struct AppInstallTests {
    private final class Opened { var urls: [URL] = [] }
    private let opened = Opened()

    init() { Sandbox.reset() }

    /// The whole app with one project in the list, whose page is open.
    private func openProject(language: String = "en", archive: Data?, isDownloadHeld: Bool = false) async throws -> Screen {
        SampleApp.publish(archive ?? Data(), isDownloadHeld: isDownloadHeld)
        if archive == nil { FakeGitHub.answer(Samples.project) }
        Sandbox.cachePopular((1...9).map { Samples.repo($0) }, minutesAgo: 1)  // a full page
        let store = AppsStore { [opened] in
            opened.urls.append($0)
        } trash: {
            try FileManager.default.removeItem(at: $0)
        }
        let screen = Screen(RootView(apps: store), language: language)
        await screen.press("project-1,")
        return screen
    }

    @Test func fromInstallingToDeleting() async throws {
        let screen = try await openProject(archive: SampleApp.archive())
        defer { screen.close() }
        await screen.press("Install")
        await screen.waitFor("Install project-1?")
        await screen.waitFor("has not been checked for viruses")
        #expect(
            screen.shows("alice/project-1, v1.2,") && screen.shows("has not been checked for viruses")
                && screen.shows("accept responsibility"))
        #expect(!screen.shows("Back to list"), "the page rests while the question is open")
        await screen.press("Yes, install and run")
        await eventually("the app starts", within: 10) { opened.urls.count == 1 }
        await screen.waitFor("Installed, v1.2")
        await screen.press("Run project")
        await eventually("it starts again") { opened.urls.count == 2 }
        await screen.press("Move to Trash")
        await screen.waitUntilGone("Installed, v1.2")
        #expect(screen.button("Install") != nil)
    }

    @Test func escapeAnswersNoAndKeepsThePage() async throws {
        let screen = try await openProject(archive: SampleApp.archive())
        defer { screen.close() }
        await screen.press("Install")
        await screen.waitFor("Install project-1?")
        await screen.pressEscape()
        await screen.waitUntilGone("Install project-1?")
        #expect(screen.shows("Back to list") && opened.urls.isEmpty && !FakeGitHub.allURLs.contains(SampleApp.link))
    }

    @Test func aDownloadShowsProgressAndCanBeStopped() async throws {
        let screen = try await openProject(archive: SampleApp.archive(), isDownloadHeld: true)
        defer { screen.close() }
        await screen.press("Install")
        await screen.press("Yes, install and run")
        await screen.waitFor("Downloading, 0%")
        await screen.press("Stop")
        await screen.waitUntilGone("Downloading")
        #expect(screen.button("Install") != nil && opened.urls.isEmpty)
    }

    @Test func aRefusedFileIsExplained() async throws {
        let screen = try await openProject(archive: Data("not an app".utf8))
        defer { screen.close() }
        await screen.press("Install")
        await screen.press("Yes, install and run")
        await screen.waitFor("project-1 did not work out")
        #expect(screen.shows("did not pass the check"))
        await screen.press("OK")
        await screen.waitUntilGone("did not pass the check")
        #expect(screen.button("Install") != nil)
    }

    @Test func aProjectWithoutAnAppHasNoButton() async throws {
        let screen = try await openProject(archive: nil)
        defer { screen.close() }
        await screen.waitFor("The author has not published a ready Mac app")
        #expect(screen.button("Install") == nil)
    }

    @Test(arguments: [
        (AppError.noApp, "has not published"), (.rateLimited, "limit"), (.unavailable, "could not be reached"),
        (.damaged, "did not pass"), (.needsNewerSystem("27.0"), "needs macOS 27.0"), (.cannotStore, "free space"),
        (.cannotOpen, "could not open it"), (.cannotDelete, "moved to the Trash"),
    ])
    func everyProblemHasItsOwnWords(error: AppError, words: String) async {
        let screen = Screen(AppDialog.message(for: error))
        defer { screen.close() }
        await screen.waitFor(words)
    }

    @Test func theTileKeepsShowingTheProgress() async throws {
        SampleApp.publish(try SampleApp.archive(), isDownloadHeld: true)
        let store = AppsStore { [opened] in opened.urls.append($0) }
        let screen = Screen(RepoGrid(repos: [Samples.repo()]) { _ in }.environmentObject(store).environmentObject(SavedStore()))
        defer { screen.close() }
        await screen.waitFor("project-1")
        try await screen.hover("project-1,")
        await screen.press("Install and run")
        await eventually("the question") { store.offer != nil }
        store.acceptOffer()
        try await screen.moveAway()
        #expect(screen.shows("Stop"))
        await screen.press("Stop")
        await screen.waitUntilGone("Stop")
        #expect(store.installed.isEmpty)
    }
}
