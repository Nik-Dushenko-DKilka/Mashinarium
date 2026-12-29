import Foundation

extension Release {
    #if arch(arm64)
        static let isAppleSilicon = true
    #else
        static let isAppleSilicon = false
    #endif

    /// The archive with a ready Mac app for this processor, if the author attached one.
    func macApp(appleSilicon: Bool = isAppleSilicon) -> Asset? {
        let own = appleSilicon ? #/arm64|aarch64|apple.?silicon/# : #/x86_64|x64|amd64|intel/#
        let foreign = appleSilicon ? #/x86_64|x64|amd64|intel/# : #/arm64|aarch64|apple.?silicon/#
        let candidates = (assets ?? []).filter { asset in
            let name = asset.name.lowercased()
            return name.hasSuffix(".zip") && name.contains(#/mac|darwin|osx|\.app\.zip$/#) && asset.isOnGitHub
                && (!name.contains(foreign) || name.contains(own))
        }
        return candidates.first { $0.name.lowercased().contains(own) } ?? candidates.first
    }
}

private extension Release.Asset {
    var isOnGitHub: Bool { browserDownloadUrl.scheme == "https" && browserDownloadUrl.host() == "github.com" }
}
