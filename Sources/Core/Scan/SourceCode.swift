import Foundation

/// A copy of a project's code at one commit. It is only read, never built or started.
struct SourceCode {
    let commit: String
    let folder: URL

    static func fetch(_ repo: Repo, into workshop: URL) async throws -> SourceCode {
        let commit = try await GitHubClient().latestCommit(of: repo)
        let archive = workshop.appending(path: "code.zip"), unpacked = workshop.appending(path: "code")
        try await Download.file(URL(string: "https://github.com/\(repo.fullName)/archive/\(commit).zip")!, to: archive) { _ in }
        let ditto = URL(fileURLWithPath: "/usr/bin/ditto")
        guard try await CommandLineTool.run(ditto, ["-x", "-k", archive.path, unpacked.path], atMost: 300).status == 0 else {
            throw ScanError.unavailable
        }
        removeLinks(in: unpacked)
        return SourceCode(commit: commit, folder: unpacked)
    }

    /// A link could lead the check to the person's own files.
    private static func removeLinks(in folder: URL) {
        let files = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: [.isSymbolicLinkKey])
        for case let file as URL in files ?? .init() where (try? file.resourceValues(forKeys: [.isSymbolicLinkKey]))?.isSymbolicLink == true
        {
            try? FileManager.default.removeItem(at: file)
        }
    }
}
