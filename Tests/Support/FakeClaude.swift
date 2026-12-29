import Foundation
@testable import Mashinarium

/// A small script that answers like Claude Code and writes down how it was called.
final class FakeClaude {
    let folder = FileManager.default.temporaryDirectory.appending(path: "fake-claude-\(UUID().uuidString)")
    var tool: ClaudeCode { ClaudeCode(candidates: [folder.appending(path: "missing"), folder.appending(path: "claude")]) }

    init(version: String = "2.1.300", isSignedIn: Bool = true) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let script = """
            #!/bin/sh
            cd_from="$PWD"; me="\(folder.path)"
            case "$*" in
              --version) echo "\(version) (Claude Code)"; exit;;
              "auth status") echo '{"loggedIn": \(isSignedIn), "email": "x"}'; exit;;
            esac
            count=$(ls "$me" | grep -c request); n=$((count + 1))
            cat > "$me/request-$n"; printf '%s\\n' "$@" > "$me/arguments"; find "$cd_from" > "$me/files"
            [ -f "$me/wait" ] && exec sleep 30
            if [ -f "$me/reply-$n" ]; then cat "$me/reply-$n"; else cat "$me/reply"; fi
            """
        let file = folder.appending(path: "claude")
        try Data(script.utf8).write(to: file)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: file.path)
    }

    deinit { try? FileManager.default.removeItem(at: folder) }

    /// The answer to one step, or to all that have none of their own.
    func reply(_ summary: String, _ severities: ScanAnswer.Finding.Severity..., toStep step: Int? = nil) throws {
        let findings = severities.map {
            ["severity": $0.rawValue, "file": "main.sh", "line": 3, "title": "A \($0) thing", "explanation": "Because"] as [String: Any]
        }
        try reply(
            raw: ["is_error": false, "subtype": "success", "structured_output": ["summary": summary, "findings": findings]], toStep: step)
    }

    func reply(raw: [String: Any], toStep step: Int? = nil) throws {
        try JSONSerialization.data(withJSONObject: raw).write(to: folder.appending(path: step.map { "reply-\($0)" } ?? "reply"))
    }

    func hang() throws { try Data().write(to: folder.appending(path: "wait")) }

    func note(_ name: String) -> String { (try? String(contentsOf: folder.appending(path: name), encoding: .utf8)) ?? "" }
    var requestCount: Int { Sandbox.files(in: folder).filter { $0.hasPrefix("request") }.count }
}

enum SampleCode {
    static let commit = "abcdef1234567890"

    /// Answers like a project whose code can be downloaded.
    static func publish(release: FakeGitHub.Reply? = nil, commit: String = commit) throws {
        let place = FileManager.default.temporaryDirectory.appending(path: "sample-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: place) }
        let project = place.appending(path: "project-1-abc")
        try FileManager.default.createDirectory(at: project, withIntermediateDirectories: true)
        try Data("echo hello".utf8).write(to: project.appending(path: "main.sh"))
        try FileManager.default.createSymbolicLink(at: project.appending(path: "link"), withDestinationURL: .homeDirectory)
        let archive = place.appending(path: "code.zip")
        try Process.run(URL(fileURLWithPath: "/usr/bin/ditto"), arguments: ["-c", "-k", "--keepParent", project.path, archive.path])
            .waitUntilExit()
        let data = try Data(contentsOf: archive)
        FakeGitHub.answer { url in
            switch url.absoluteString {
            case "https://api.github.com/repos/alice/project-1/commits/HEAD": .json(["sha": commit])
            case "https://github.com/alice/project-1/archive/\(commit).zip": .init(body: data)
            case "https://api.github.com/repos/alice/project-1/releases/latest": release ?? Samples.project(url)
            default: Samples.project(url)
            }
        }
    }
}
