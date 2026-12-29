import Foundation
import Testing
@testable import Mashinarium

struct AppInstallerTests {
    init() { Sandbox.reset() }

    @discardableResult
    private func install(_ archive: Data, digest: String? = nil, system: Int = 26) async throws -> InstalledApp {
        SampleApp.publish(archive)
        let version = OperatingSystemVersion(majorVersion: system, minorVersion: 0, patchVersion: 0)
        let asset = Release.Asset(
            name: "Tool-macOS.zip", size: archive.count, browserDownloadUrl: URL(string: SampleApp.link)!, digest: digest)
        return try await AppInstaller(system: version).install(asset, version: "v1.2", repoID: 1) { _ in }
    }

    @Test(arguments: [nil, "Tool 1.2"])
    func installsAnAppFromTheTopOrFromAFolder(folder: String?) async throws {
        let archive = try SampleApp.archive(inFolder: folder)
        let app = try await install(archive, digest: SampleApp.digest(archive))
        #expect(app == InstalledApp(repoID: 1, fileName: "Tool.app", version: "v1.2") && app.exists)
        #expect(app.url.path.hasPrefix(Sandbox.support.path))
    }

    @Test func aNewVersionReplacesTheOldOne() async throws {
        try await install(SampleApp.archive(name: "Old"))
        try await install(SampleApp.archive(name: "New"))
        #expect(Sandbox.files(in: InstalledApp.folder(for: 1)) == ["New.app"])
    }

    @Test func macOSChecksTheAppBeforeItsFirstStart() async throws {
        let app = try await install(SampleApp.archive())
        for file in [app.url, app.url.appending(path: "Contents/MacOS/Tool")] {
            #expect(try file.resourceValues(forKeys: [.quarantinePropertiesKey]).quarantineProperties != nil, "\(file.lastPathComponent)")
        }
    }

    @Test func aReplacedFileIsRefused() async throws {
        let archive = try SampleApp.archive()
        await #expect(throws: AppError.damaged) { try await install(archive, digest: SampleApp.digest(Data("other".utf8))) }
        #expect(Sandbox.files(in: InstalledApp.folder).isEmpty)
    }

    @Test func brokenAppsAreRefused() async throws {
        let files = FileManager.default
        let archives = [
            Data("not an archive".utf8),
            try SampleApp.archive { try Data("changed".utf8).write(to: $0.appending(path: "Contents/MacOS/Tool")) },
            try SampleApp.archive { try files.removeItem(at: $0) },
            try SampleApp.archive { try files.removeItem(at: $0.appending(path: "Contents/Info.plist")) },
            // Two apps leave open which one is meant.
            try SampleApp.archive { try files.copyItem(at: $0, to: $0.deletingLastPathComponent().appending(path: "B.app")) },
            // A link could lead to a program outside the archive.
            try SampleApp.archive {
                try files.removeItem(at: $0)
                try files.createSymbolicLink(at: $0, withDestinationURL: URL(fileURLWithPath: "/System/Applications/Chess.app"))
            },
        ]
        for (number, archive) in archives.enumerated() {
            await #expect(throws: AppError.damaged, "archive \(number)") { try await install(archive) }
        }
        #expect(Sandbox.files(in: InstalledApp.folder).isEmpty)
    }

    @Test(arguments: [("26.0", 26, true), ("26.1", 26, false), ("14", 26, true), ("26", 15, false)])
    func theSystemMustBeNewEnough(needed: String, system: Int, fits: Bool) async throws {
        let archive = try SampleApp.archive(minimumSystem: needed)
        if fits {
            try await install(archive, system: system)
        } else {
            await #expect(throws: AppError.needsNewerSystem(needed)) { try await install(archive, system: system) }
        }
    }

    @Test func leavesNoTemporaryFiles() async throws {
        func leftovers() -> [String] {
            Sandbox.files(in: FileManager.default.temporaryDirectory).filter { $0.hasPrefix("mashinarium-") }
        }
        let before = leftovers()
        try await install(SampleApp.archive())
        _ = try? await install(Data("broken".utf8))
        #expect(leftovers() == before)
    }
}
