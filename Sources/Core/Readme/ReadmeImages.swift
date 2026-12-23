import Foundation

enum ReadmeImages {
    /// Up to three screenshots, skipping badges, logos and files hosted outside GitHub.
    static func find(in markdown: String, baseURL: URL) -> [URL] {
        let inline = markdown.matches(of: #/!\[[^\]]*\]\(\s*<?([^)\s>]+)/#).map { ($0.range.lowerBound, String($0.1), "") }
        let html = markdown.matches(of: #/(?i)<img\b[^>]*?\bsrc\s*=\s*["']([^"']+)["'][^>]*>/#)
            .map { ($0.range.lowerBound, String($0.1), String($0.0)) }
        var result: [URL] = []
        for (_, source, tag) in (inline + html).sorted(by: { $0.0 < $1.0 }) where !isSmall(tag) {
            guard let url = URL(string: source, relativeTo: baseURL)?.absoluteURL,
                isScreenshot(url), !result.contains(url)
            else { continue }
            result.append(url)
            if result.count == 3 { break }
        }
        return result
    }

    private static func isSmall(_ tag: String) -> Bool {
        guard let width = tag.firstMatch(of: #/(?i)\bwidth\s*=\s*["']?(\d+)(?!\d*%)/#), let value = Int(width.1) else { return false }
        return value < 300
    }

    private static func isScreenshot(_ url: URL) -> Bool {
        guard url.scheme == "https", let host = url.host() else { return false }
        let isOnGitHub =
            host == "raw.githubusercontent.com" || host == "user-images.githubusercontent.com"
            || (host == "github.com" && url.path().contains("/assets/"))
        let isPicture =
            ["png", "jpg", "jpeg", "gif", "webp"].contains(url.pathExtension.lowercased())
            || url.path().contains("/assets/") && url.pathExtension.isEmpty
        return isOnGitHub && isPicture && !url.lastPathComponent.contains(#/(?i)logo|icon|badge|avatar/#)
    }
}
