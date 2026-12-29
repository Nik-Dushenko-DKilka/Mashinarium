import AppKit

/// Keeps one window open. In development it swaps in each new build of the UI, the finished app has it built in.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var window: MainWindow!

    func applicationDidFinishLaunching(_ notification: Notification) {
        window = MainWindow()
        #if STANDALONE
            window.contentView = Unmanaged<NSView>.fromOpaque(makeRootView()).takeRetainedValue()
        #else
            reloadIfNeeded()
            Timer.scheduledTimer(withTimeInterval: 0.3, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated { self?.reloadIfNeeded() }
            }
        #endif
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    #if !STANDALONE
        private let devDir = Bundle.main.bundleURL.deletingLastPathComponent()
        private var loaded = ""

        private func reloadIfNeeded() {
            guard let name = try? String(contentsOf: devDir.appendingPathComponent("current"), encoding: .utf8),
                name != loaded
            else { return }
            loaded = name
            guard let handle = dlopen(devDir.appendingPathComponent(name).path, RTLD_NOW | RTLD_LOCAL),
                let symbol = dlsym(handle, "makeRootView")
            else {
                NSLog("UI load failed: %@", String(cString: dlerror()))
                return
            }
            typealias Factory = @convention(c) () -> UnsafeMutableRawPointer
            let pointer = unsafeBitCast(symbol, to: Factory.self)()
            window.contentView = Unmanaged<NSView>.fromOpaque(pointer).takeRetainedValue()
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in self?.snapshot() }
        }

        /// Saves a picture of this window only, for checking the design without screen access.
        private func snapshot() {
            guard let view = window.contentView,
                let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)
            else { return }
            view.cacheDisplay(in: view.bounds, to: rep)
            try? rep.representation(using: .png, properties: [:])?
                .write(to: devDir.appendingPathComponent("snapshot.png"))
        }
    #endif
}
