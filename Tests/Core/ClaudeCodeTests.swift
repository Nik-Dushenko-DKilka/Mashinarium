import Foundation
import Testing
@testable import Mashinarium

struct ClaudeCodeTests {
    @Test func tellsWhetherItCanBeUsed() async throws {
        #expect(await ClaudeCode(candidates: []).status() == .missing)
        let cases: [(FakeClaude, ClaudeCode.Status)] = [
            (try FakeClaude(), .ready("2.1.300")),
            (try FakeClaude(version: ClaudeCode.oldestVersion), .ready("2.1.248")),
            (try FakeClaude(isSignedIn: false), .signedOut),
            (try FakeClaude(version: "2.1.99"), .outdated("2.1.99")),
            (try FakeClaude(version: "broken"), .missing),
        ]
        for (claude, status) in cases { #expect(await claude.tool.status() == status) }
    }

    @Test func looksWhereTheInstallersPutIt() throws {
        let home = FileManager.default.temporaryDirectory.appending(path: "home-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: home) }
        for version in ["v9.1.0", "v22.0.0"] {
            try FileManager.default.createDirectory(
                at: home.appending(path: ".nvm/versions/node/\(version)"), withIntermediateDirectories: true)
        }
        let paths = ClaudeCode.usualPlaces(home: home).map(\.path)
        #expect(paths.first == home.path + "/.local/bin/claude" && paths.contains("/opt/homebrew/bin/claude"))
        #expect(paths.suffix(2).map { $0.contains("v22.0.0") } == [true, false], "the newest Node.js comes first")
    }

    @Test func aProgramThatTakesTooLongIsStopped() async throws {
        let start = Date()
        let output = try await CommandLineTool.run(URL(fileURLWithPath: "/bin/sleep"), ["20"], atMost: 0.2)
        #expect(output.status != 0 && Date().timeIntervalSince(start) < 5)
    }
}
