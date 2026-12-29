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
        await screen.press("Check the code")
        await eventually("the report appears", within: 10) { screen.shows("Dangerous, do not install") }
        for text in ["It sends your keys away.", "A high thing", "Because", "main.sh:3", "abcdef1,", "This is not a guarantee"] {
            #expect(screen.shows(text), "\(text)")
        }
        #expect(screen.button("Check again") != nil)
    }

    @Test func withoutClaudeCodeTheWayLeadsToTheSettings() async {
        let screen = openApp(ClaudeCode(candidates: []))
        defer { screen.close() }
        await screen.press("project-1,")
        await screen.press("Check the code")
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
        #expect(steps() == 4)
        await screen.press("Add a step")
        #expect(steps() == 5)
        await screen.press("Delete step")
        #expect(steps() == 4 && ScanSettings().steps.count == 4)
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
