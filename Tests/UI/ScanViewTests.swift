import SwiftUI
import Testing
@testable import Mashinarium

@MainActor
struct ScanViewTests {
    private let claude: FakeClaude

    init() throws {
        Sandbox.reset()
        claude = try FakeClaude()
        try SampleCode.publish()
        Sandbox.cachePopular((1...9).map { Samples.repo($0) }, minutesAgo: 1)
    }

    private func openApp(_ tool: ClaudeCode? = nil) -> Screen {
        Screen(RootView(scans: ScanStore(claude: tool ?? claude.tool)), height: 2000)
    }

    @Test func aDangerousProjectIsReported() async throws {
        try claude.reply("It sends your keys away.", .high)
        let screen = openApp()
        defer { screen.close() }
        await screen.press("project-1,")
        await screen.press("Check for viruses")
        await eventually("the report appears", within: 10) { screen.shows("Dangerous, do not install") }
        for text in ["It sends your keys away.", "A high thing", "Because", "main.sh:3", "abcdef1,", "This is not a guarantee"] {
            #expect(screen.shows(text), "\(text)")
        }
        #expect(screen.button("Check for viruses") != nil)
    }

    @Test func theQuestionBeforeInstallingLeadsToTheCheck() async throws {
        try claude.reply("Just a clock.", .low)
        let release = FakeGitHub.Reply.json(SampleApp.releaseJSON(try SampleApp.archive()))
        try SampleCode.publish(release: release)
        let screen = openApp()
        defer { screen.close() }
        await screen.waitFor("project-1")
        try await screen.hover("project-1,")
        await screen.press("Install and run")  // on the tile, so no page is open yet
        await screen.waitFor("Install project-1?")
        #expect(screen.button("Cancel") != nil && screen.button("Yes, install and run") != nil)
        await screen.press("Check for viruses")
        await eventually("the page shows the report", within: 10) { screen.shows("Nothing suspicious found") }
        #expect(screen.shows("Back to list") && !FakeGitHub.allURLs.contains(SampleApp.link))

        await screen.press("Install")
        await screen.waitFor("Install project-1?")
        await screen.waitFor("The app comes from release v1.2")
        #expect(screen.shows("Nothing suspicious found") && !screen.shows("accept responsibility"))
        #expect(screen.button("Check for viruses") == nil, "a current check needs no other one")
        await screen.press("Cancel")

        try SampleCode.publish(release: release, commit: "fedcba0987654321")
        await screen.press("Install")
        await screen.waitFor("The project has changed since the last check")
        #expect(screen.shows("accept responsibility"))
    }

    @Test func theNextQuestionLooksAtItsOwnCheck() async throws {
        try claude.reply("Just a clock.")
        let scans = ScanStore(claude: claude.tool)
        scans.scan(Samples.repo())
        await eventually("the check ends", within: 10) { scans.work.isEmpty }
        let release = FakeGitHub.Reply.json(SampleApp.releaseJSON(try SampleApp.archive()))
        FakeGitHub.answer { $0.path().hasSuffix("/latest") ? release : .offline }
        let apps = AppsStore { _ in }
        for id in [2, 1] {
            apps.run(Samples.repo(id))
            await eventually("the offer is ready") { apps.work.isEmpty }
        }
        let screen = Screen(RootView(apps: apps, scans: scans))
        defer { screen.close() }
        await screen.waitFor("Install project-2?")
        await screen.waitFor("has not been checked for viruses")
        await screen.press("Cancel")
        await screen.waitFor("Install project-1?")
        await screen.waitFor("the last check may be out of date")
        #expect(screen.shows("accept responsibility") && !screen.shows("Nothing suspicious found"))
    }

    @Test func anUnchangedProjectShowsTheSavedResult() async throws {
        try claude.reply("Just a clock.")
        let screen = openApp()
        defer { screen.close() }
        await screen.press("project-1,")
        await screen.press("Check for viruses")
        await eventually("the report appears", within: 10) { screen.shows("Just a clock.") }
        #expect(!screen.shows("saved result"))
        await screen.press("Check for viruses")
        await screen.waitFor("this is the saved result")
        #expect(claude.requestCount == 6)
    }

    @Test func withoutClaudeCodeTheWayLeadsToTheSettings() async {
        let screen = openApp(ClaudeCode(candidates: []))
        defer { screen.close() }
        await screen.press("project-1,")
        await screen.press("Check for viruses")
        await screen.waitFor("Claude Code is not connected yet.")
        await screen.press("Open settings")
        await screen.waitFor("Claude Code is not installed on this Mac.")
        #expect(screen.shows("How to install"))
    }

    @Test func theSettingsShowTheConnectionAndTheSteps() async {
        let screen = openApp()
        defer { screen.close() }
        await screen.press("Settings")
        await screen.waitFor("Connected, version 2.1.300")
        #expect(!screen.shows("How to install"))
        func steps() -> Int { screen.elements.filter { $0.role == "AXButton" && $0.text == "Delete step" }.count }
        #expect(steps() == 6)
        await screen.press("Add a step")
        #expect(steps() == 7)
        await screen.press("Delete step")
        #expect(steps() == 6 && ScanSettings().steps.count == 6)
        await screen.press("Move down")
        await screen.press("Restore the original steps")
        #expect(ScanSettings().steps.map(\.title) == ScanStep.defaults.map(\.title))
    }

    @Test(arguments: [
        (ScanError.rateLimited, "limit"), (.unavailable, "could not be downloaded"), (.tooLarge, "too large"),
        (.failed(""), "without an answer"), (.failed("No limit left"), "No limit left"), (.noSteps, "turned off or empty"),
    ])
    func everyProblemHasItsOwnWords(error: ScanError, words: String) async {
        let screen = Screen(ProjectSecurity.message(for: error))
        defer { screen.close() }
        await screen.waitFor(words)
    }
}
