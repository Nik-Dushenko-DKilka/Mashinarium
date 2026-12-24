import Foundation

/// The person's own Claude Code. It signs in by itself: Mashinarium never sees passwords, keys or tokens.
struct ClaudeCode: Sendable {
    enum Status: Equatable {
        case missing, signedOut
        case outdated(String)
        case ready(String)
    }

    /// The first version with a mode that can only read one folder.
    static let oldestVersion = "2.1.248"

    private struct Account: Decodable { let loggedIn: Bool }

    var candidates = Self.usualPlaces()

    var program: URL? { candidates.first { FileManager.default.isExecutableFile(atPath: $0.path) } }

    func status() async -> Status {
        guard let program else { return .missing }
        guard let output = try? await CommandLineTool.run(program, ["--version"]), output.status == 0,
            let version = String(decoding: output.data, as: UTF8.self).firstMatch(of: #/\d+\.\d+\.\d+/#).map({ String($0.0) })
        else { return .missing }
        guard version.compare(Self.oldestVersion, options: .numeric) != .orderedAscending else { return .outdated(version) }
        let account = try? await CommandLineTool.run(program, ["auth", "status"])
        let isSignedIn = account.flatMap { try? JSONDecoder().decode(Account.self, from: $0.data) }?.loggedIn == true
        return isSignedIn ? .ready(version) : .signedOut
    }

    /// Apps do not know the paths from the person's terminal, so the places used by the installers are searched.
    static func usualPlaces(home: URL = .homeDirectory) -> [URL] {
        let nodes = home.appending(path: ".nvm/versions/node")
        let versions = ((try? FileManager.default.contentsOfDirectory(atPath: nodes.path)) ?? [])
            .sorted { $0.compare($1, options: .numeric) == .orderedDescending }
        return [home.appending(path: ".local/bin/claude"), home.appending(path: ".claude/local/claude")]
            + ["/opt/homebrew/bin/claude", "/usr/local/bin/claude"].map { URL(fileURLWithPath: $0) }
            + versions.map { nodes.appending(path: "\($0)/bin/claude") }
    }
}
