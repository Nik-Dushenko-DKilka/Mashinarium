import Foundation
import Testing
@testable import Mashinarium

@MainActor
struct ScanStoreTests {
    private let claude: FakeClaude
    private let repo = Samples.repo()

    init() throws {
        Sandbox.reset()
        claude = try FakeClaude()
        try SampleCode.publish()
    }

    private func scan(_ store: ScanStore) async {
        store.scan(repo)
        await eventually("the check ends", within: 10) { store.work.isEmpty }
    }

    @Test func everyStepSeesTheEarlierFindings() async throws {
        try claude.reply("First look", .high, .low)
        try claude.reply("All in all", .low, .medium, toStep: 6)
        let store = ScanStore(claude: claude.tool)
        await scan(store)
        let report = try #require(store.reports[1])
        #expect(store.errors.isEmpty && claude.requestCount == 6)
        #expect(
            !claude.note("request-1").contains("earlier steps") && claude.note("request-1").contains(store.settings.steps[0].instructions))
        #expect(claude.note("request-2").contains("First look") && claude.note("request-6").contains("A high thing"))
        #expect(report.commit == SampleCode.commit && report.answer.summary == "All in all", "the last step has the last word")
        #expect(report.verdict == .risky && report.findings.map(\.severity) == [.medium, .low], "the worst come first")

        let relaunched = ScanStore(claude: claude.tool)
        relaunched.loadReport(of: repo)
        #expect(relaunched.reports[1]?.answer == report.answer)
    }

    @Test func claudeCodeMayOnlyReadTheProject() async throws {
        try claude.reply("Fine")
        let before = Sandbox.leftovers()
        let store = ScanStore(claude: claude.tool)
        store.settings.model = .haiku
        await scan(store)
        let arguments = claude.note("arguments")
        for part in [
            "--tools\nRead,Grep,Glob\n", "--restricted\n", "--safe-mode\n", "dontAsk", "--setting-sources\n\n", "--strict-mcp-config",
            "haiku", "in this language: English", "a superficial look is not a check",
            "openly does for its promised function is not a finding",
        ] {
            #expect(arguments.contains(part), "\(part)")
        }
        let files = claude.note("files")
        #expect(files.contains("main.sh") && !files.contains("link"), "links could lead out of the project")
        #expect(store.reports[1]?.verdict == .nothingFound)
        await Sandbox.expectNoLeftovers(besides: before)
    }

    @Test func onlyChosenStepsRun() async throws {
        try claude.reply("Fine")
        let store = ScanStore(claude: claude.tool)
        for index in 1...5 { store.settings.steps[index].isOn = false }
        await scan(store)
        #expect(claude.requestCount == 1 && store.reports[1] != nil)
        store.settings.steps[0].instructions = "  \n"
        await scan(store)
        #expect(claude.requestCount == 1 && store.errors[1] == .noSteps)
    }

    @Test func problemsNeverLookLikeAResult() async throws {
        let store = ScanStore(claude: claude.tool)
        let replies: [([String: Any], ScanError)] = [
            (["is_error": true, "subtype": "success", "result": "Limit reached"], .failed("Limit reached")),
            (["is_error": true, "subtype": "error_max_budget_usd"], .tooLarge),
            (["is_error": false, "subtype": "success", "result": "All clean"], .failed("All clean")),
            (["something": "else"], .failed("")),
        ]
        for (reply, error) in replies {
            try claude.reply(raw: reply)
            await scan(store)
            #expect(store.errors[1] == error && store.reports.isEmpty)
        }
        FakeGitHub.answer { _ in .status(403) }
        await scan(store)
        #expect(store.errors[1] == .rateLimited)
        FakeGitHub.answer { _ in .offline }
        await scan(store)
        #expect(store.errors[1] == .unavailable)
    }

    @Test func onlyNewCodeOrNewSettingsAreCheckedAgain() async throws {
        try claude.reply("Fine")
        await scan(ScanStore(claude: claude.tool))
        #expect(claude.requestCount == 6)

        let offline = ScanStore(claude: ClaudeCode(candidates: []))  // the saved report needs no Claude Code
        await scan(offline)
        #expect(offline.unchanged == [1] && offline.errors.isEmpty && offline.reports[1] != nil)

        let store = ScanStore(claude: claude.tool)
        store.settings.steps[0].instructions += " And look at the icons."
        await scan(store)
        #expect(claude.requestCount == 12 && store.unchanged.isEmpty)

        try SampleCode.publish(commit: "fedcba0987654321")
        await store.refreshReport(of: repo)
        #expect(store.outdated == [1] && store.lastCheck(of: repo) == .codeChanged && store.reports[1] != nil)
        await scan(store)
        #expect(claude.requestCount == 18 && store.outdated.isEmpty)
        let report = try #require(store.reports[1])
        #expect(report.commit == "fedcba0987654321" && store.lastCheck(of: repo) == .current(report))
    }

    @Test func aReportCountsOnlyWhileItIsKnownToBeCurrent() async throws {
        try claude.reply("Fine")
        let first = ScanStore(claude: claude.tool)
        #expect(first.lastCheck(of: repo) == .none)
        await scan(first)
        let report = try #require(first.reports[1])

        let store = ScanStore(claude: claude.tool)
        await store.refreshReport(of: repo)
        #expect(store.lastCheck(of: repo) == .current(report))
        for reply in [FakeGitHub.Reply.offline, .status(403)] {
            FakeGitHub.answer { _ in reply }
            await store.refreshReport(of: repo)
            #expect(store.lastCheck(of: repo) == .unknown)
        }
        try SampleCode.publish()
        await store.refreshReport(of: repo)
        store.settings.model = .haiku
        #expect(store.lastCheck(of: repo) == .settingsChanged)
        store.settings.model = .sonnet
        #expect(store.lastCheck(of: repo) == .current(report))
    }

    @Test func withoutClaudeCodeNothingIsDownloaded() async {
        let store = ScanStore(claude: ClaudeCode(candidates: []))
        await scan(store)
        #expect(store.errors[1] == .notConnected && FakeGitHub.allURLs.isEmpty)
    }

    @Test func aCheckCanBeStopped() async throws {
        try claude.hang()
        let store = ScanStore(claude: claude.tool)
        store.scan(repo)
        await eventually("the first step runs", within: 10) { claude.requestCount == 1 }
        #expect(store.work[1] == .step(1, of: 6, store.settings.steps[0].title))
        store.scan(repo)  // a second press changes nothing
        store.stop(repo)
        await eventually("it stops") { store.work.isEmpty }
        #expect(store.errors.isEmpty && store.reports.isEmpty)
    }
}
