import Foundation

/// An app that Mashinarium has installed from a project's release.
struct InstalledApp: Codable, Equatable {
    /// Every project has a folder of its own, so apps with equal names never replace each other.
    static let folder = URL.applicationSupportDirectory.appending(path: "Mashinarium/Apps")

    let repoID: Int
    /// "VibeVoicer.app"
    let fileName: String
    let version: String

    static func folder(for repoID: Int) -> URL { folder.appending(path: String(repoID)) }

    var url: URL { Self.folder(for: repoID).appending(path: fileName) }
    var exists: Bool { FileManager.default.fileExists(atPath: url.path) }
}
