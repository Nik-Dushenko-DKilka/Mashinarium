import AppKit
import Testing

/// Runs all tests without Xcode. Started by scripts/test.sh, which prepares a throwaway home folder.
@main
struct TestMain {
    static func main() async {
        // The tests erase saved projects and caches, so they must never run in the real home folder.
        guard NSHomeDirectory().contains("mashinarium-test-home") else {
            print("Run the tests with scripts/test.sh")
            exit(2)
        }
        URLProtocol.registerClass(FakeGitHub.self)
        await MainActor.run {
            _ = NSApplication.shared.setActivationPolicy(.prohibited)
            // SwiftUI describes its views to the tests only when an accessibility client is around.
            NSApp.accessibilitySetValue(true, forAttribute: .init(rawValue: "AXEnhancedUserInterface"))
        }
        await Testing.__swiftPMEntryPoint() as Never
    }
}
