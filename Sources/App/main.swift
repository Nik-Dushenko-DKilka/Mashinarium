import AppKit

/// Development host: keeps one window open and swaps in each new build of the UI.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let devDir = Bundle.main.bundleURL.deletingLastPathComponent()
    private var window: MainWindow!
    private var loaded = ""

    func applicationDidFinishLaunching(_ notification: Notification) {
        window = MainWindow()
        reloadIfNeeded()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        Timer.scheduledTimer(withTimeInterval: 0.3, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.reloadIfNeeded() }
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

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
}

let app = NSApplication.shared
let delegate = MainActor.assumeIsolated { AppDelegate() }
app.delegate = delegate
app.setActivationPolicy(.regular)
let menu = NSMenu()
let item = NSMenuItem()
menu.addItem(item)
item.submenu = NSMenu()
item.submenu?.addItem(
    withTitle: NSLocalizedString("menu.quit", comment: ""), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
app.mainMenu = menu
app.run()
