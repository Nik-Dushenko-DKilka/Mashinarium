import CoreServices
import CryptoKit
import Foundation

/// Turns an archive from a release into an installed app. Nothing from the archive is started here.
struct AppInstaller {
    enum Step: Equatable {
        case downloading(Double)
        case unpacking
    }

    var system = ProcessInfo.processInfo.operatingSystemVersion

    func install(
        _ asset: Release.Asset, version: String, repoID: Int, onStep: @escaping @Sendable (Step) -> Void
    ) async throws -> InstalledApp {
        let files = FileManager.default
        let workshop = files.temporaryDirectory.appending(path: "mashinarium-\(UUID().uuidString)")
        do { try files.createDirectory(at: workshop, withIntermediateDirectories: true) } catch { throw AppError.cannotStore }
        defer { try? files.removeItem(at: workshop) }

        onStep(.downloading(0))
        let archive = workshop.appending(path: "archive.zip")
        try await Download.file(asset.browserDownloadUrl, to: archive) { onStep(.downloading($0)) }

        onStep(.unpacking)
        try Self.check(archive, against: asset.digest)
        try Self.quarantine(archive, from: asset.browserDownloadUrl)
        let unpacked = workshop.appending(path: "unpacked")
        guard Self.run("/usr/bin/ditto", "-x", "-k", archive.path, unpacked.path) else { throw AppError.damaged }
        let app = try Self.findApp(in: unpacked)
        try check(app)
        try Task.checkCancellation()

        let installed = InstalledApp(repoID: repoID, fileName: app.lastPathComponent, version: version)
        let home = InstalledApp.folder(for: repoID)
        do {
            try? files.removeItem(at: home)
            try files.createDirectory(at: home, withIntermediateDirectories: true)
            try files.moveItem(at: app, to: installed.url)
        } catch {
            throw AppError.cannotStore
        }
        return installed
    }

    private static func check(_ archive: URL, against digest: String?) throws {
        guard let digest else { return }
        guard let data = try? Data(contentsOf: archive, options: .mappedIfSafe) else { throw AppError.damaged }
        let actual = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        guard digest == "sha256:" + actual else { throw AppError.damaged }
    }

    /// Marks the archive as downloaded, as browsers do. Unpacking passes the mark on, so macOS checks the app before its first start.
    private static func quarantine(_ archive: URL, from source: URL) throws {
        var archive = archive
        var values = URLResourceValues()
        values.quarantineProperties = [
            kLSQuarantineTypeKey as String: kLSQuarantineTypeWebDownload as String,
            kLSQuarantineAgentNameKey as String: "Mashinarium",
            kLSQuarantineDataURLKey as String: source,
        ]
        do { try archive.setResourceValues(values) } catch { throw AppError.cannotStore }
    }

    /// The app lies at the top of the archive or in its only folder.
    private static func findApp(in folder: URL) throws -> URL {
        func realFolders(in folder: URL) -> [URL] {
            let keys: Set<URLResourceKey> = [.isDirectoryKey, .isSymbolicLinkKey]
            let all = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: Array(keys))) ?? []
            return all.filter {
                let values = try? $0.resourceValues(forKeys: keys)
                return values?.isDirectory == true && values?.isSymbolicLink != true && $0.lastPathComponent != "__MACOSX"
            }
        }
        let top = realFolders(in: folder)
        var apps = top.filter { $0.pathExtension == "app" }
        if apps.isEmpty, top.count == 1 { apps = realFolders(in: top[0]).filter { $0.pathExtension == "app" } }
        guard apps.count == 1 else { throw AppError.damaged }
        return apps[0]
    }

    private func check(_ app: URL) throws {
        guard let data = try? Data(contentsOf: app.appending(path: "Contents/Info.plist")),
            let info = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
            info["CFBundleExecutable"] is String,
            // The seal shows that the app is complete; it does not say who made it.
            Self.run("/usr/bin/codesign", "--verify", "--deep", "--strict", app.path)
        else { throw AppError.damaged }
        if let needed = info["LSMinimumSystemVersion"] as? String, !runs(needed) { throw AppError.needsNewerSystem(needed) }
    }

    private func runs(_ needed: String) -> Bool {
        let parts = needed.split(separator: ".").map { Int($0) ?? 0 } + [0, 0, 0]
        let mine = [system.majorVersion, system.minorVersion, system.patchVersion]
        return !mine.lexicographicallyPrecedes(parts.prefix(3))
    }

    private static func run(_ tool: String, _ arguments: String...) -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: tool)
        process.arguments = arguments
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        guard (try? process.run()) != nil else { return false }
        process.waitUntilExit()
        return process.terminationStatus == 0
    }
}
