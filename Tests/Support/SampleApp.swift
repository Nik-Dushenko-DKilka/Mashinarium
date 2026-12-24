import CryptoKit
import Foundation
@testable import Mashinarium

/// A tiny signed app in an archive, made with the same tools authors use. It is never started.
enum SampleApp {
    static let link = "https://github.com/alice/project-1/releases/download/v1.2/Tool-macOS.zip"

    static func archive(
        name: String = "Tool", minimumSystem: String = "14.0", inFolder folder: String? = nil,
        change: (URL) throws -> Void = { _ in }
    ) throws -> Data {
        let place = FileManager.default.temporaryDirectory.appending(path: "sample-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: place) }
        let top = place.appending(path: "files")
        let app = (folder.map { top.appending(path: $0) } ?? top).appending(path: "\(name).app")
        let programs = app.appending(path: "Contents/MacOS")
        try FileManager.default.createDirectory(at: programs, withIntermediateDirectories: true)
        try FileManager.default.copyItem(at: URL(fileURLWithPath: "/usr/bin/true"), to: programs.appending(path: name))
        let info = [
            "CFBundleExecutable": name, "CFBundleIdentifier": "test.\(name)", "CFBundlePackageType": "APPL",
            "LSMinimumSystemVersion": minimumSystem,
        ]
        try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0)
            .write(to: app.appending(path: "Contents/Info.plist"))
        try Data("Hello".utf8).write(to: top.appending(path: "READ ME.txt"))
        try run("/usr/bin/codesign", "--force", "--sign", "-", app.path)
        try change(app)
        let archive = place.appending(path: "archive.zip")
        try run("/usr/bin/ditto", "-c", "-k", top.path, archive.path)
        return try Data(contentsOf: archive)
    }

    static func digest(_ data: Data) -> String {
        "sha256:" + SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    static func releaseJSON(_ archive: Data, name: String = "Tool-macOS.zip", digest: String? = nil) -> [String: Any] {
        [
            "tag_name": "v1.2", "published_at": "2025-06-15T15:06:40Z",
            "assets": [
                [
                    "name": name, "size": archive.count, "browser_download_url": link,
                    "digest": digest ?? self.digest(archive),
                ]
            ],
        ]
    }

    /// Answers like a project whose latest release has this archive.
    static func publish(_ archive: Data, digest: String? = nil, isDownloadHeld: Bool = false) {
        let release = FakeGitHub.Reply.json(releaseJSON(archive, digest: digest))
        FakeGitHub.answer { url in
            if url.path().hasSuffix("/releases/latest") { return release }
            guard url.absoluteString == link else { return Samples.project(url) }
            let file = FakeGitHub.Reply(body: archive)
            return isDownloadHeld ? file.held : file
        }
    }

    private static func run(_ tool: String, _ arguments: String...) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: tool)
        process.arguments = arguments
        process.standardError = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        precondition(process.terminationStatus == 0, "\(tool) failed")
    }
}
