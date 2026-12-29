import Foundation
import Testing
@testable import Mashinarium

struct ReleaseMacTests {
    private func pick(_ names: String..., host: String = "https://github.com", appleSilicon: Bool = true) -> String? {
        let assets = names.map {
            Release.Asset(name: $0, size: 1, browserDownloadUrl: URL(string: "\(host)/a/b/\($0)")!, digest: nil)
        }
        return Release(tagName: "v1", publishedAt: nil, assets: assets).macApp(appleSilicon: appleSilicon)?.name
    }

    @Test(arguments: ["Tool-macOS.zip", "Tool.app.zip", "tool-darwin-universal.zip", "Tool-OSX.ZIP"])
    func findsAMacApp(name: String) { #expect(pick("notes.txt", "Tool-windows.zip", name) == name) }

    @Test(arguments: ["Tool.zip", "Tool-linux.zip", "Tool-win-x64.zip", "Tool-macOS.dmg", "Tool-macOS.zip.sha256"])
    func leavesOtherFilesAlone(name: String) { #expect(pick(name) == nil) }

    @Test func choosesTheProcessor() {
        let intel = "Tool-mac-x64.zip", apple = "Tool-mac-arm64.zip", both = "Tool-mac.zip"
        #expect(pick(both, intel, apple) == apple)
        #expect(pick(both, apple, intel, appleSilicon: false) == intel)
        #expect(pick(intel, both) == both)
        #expect(pick(intel) == nil)
        #expect(pick(apple, appleSilicon: false) == nil)
        #expect(pick("Tool-mac-arm64-x86_64.zip") != nil && pick("Tool-mac-arm64-x86_64.zip", appleSilicon: false) != nil)
    }

    @Test func trustsOnlyFilesOnGitHub() {
        #expect(pick("Tool-mac.zip", host: "https://github.com.evil.test") == nil)
        #expect(pick("Tool-mac.zip", host: "http://github.com") == nil)
        #expect(Release(tagName: "v1", publishedAt: nil).macApp() == nil)
    }
}
