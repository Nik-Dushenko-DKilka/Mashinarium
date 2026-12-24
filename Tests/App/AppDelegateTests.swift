import AppKit
import Testing
@testable import Mashinarium

/// The development host, loading a stand-in UI built by scripts/test.sh.
@MainActor
struct AppDelegateTests {
    private let folder = Bundle.main.bundleURL.deletingLastPathComponent()

    private func select(_ name: String) throws {
        try name.write(to: folder.appending(path: "current"), atomically: true, encoding: .utf8)
    }

    @Test func loadsNewBuildsAndSurvivesBrokenOnes() async throws {
        try? FileManager.default.removeItem(at: folder.appending(path: "snapshot.png"))
        try select("fixture.dylib")
        let known = Set(NSApp.windows.map(ObjectIdentifier.init))
        let delegate = AppDelegate()
        delegate.applicationDidFinishLaunching(Notification(name: NSApplication.didFinishLaunchingNotification))
        let window = try #require(NSApp.windows.first { $0 is MainWindow && !known.contains(ObjectIdentifier($0)) })
        window.orderOut(nil)  // never drawn on the real screen
        defer { window.orderOut(nil) }
        let first = try #require(window.contentView)
        #expect(first.identifier?.rawValue == "fake-ui")

        try await Task.sleep(for: .milliseconds(700))
        #expect(window.contentView === first, "the same build is loaded only once")

        try select("missing.dylib")
        try await Task.sleep(for: .milliseconds(500))
        #expect(window.contentView === first, "a broken build keeps the open version")

        try select("fixture.dylib")
        await eventually("the next build replaces the view") { window.contentView !== first }
        #expect(window.contentView?.identifier?.rawValue == "fake-ui")
        await eventually("a snapshot is stored") {
            FileManager.default.fileExists(atPath: folder.appending(path: "snapshot.png").path)
        }
        #expect(delegate.applicationShouldTerminateAfterLastWindowClosed(NSApp))
    }
}
