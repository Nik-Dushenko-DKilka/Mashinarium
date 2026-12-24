import AppKit

let app = NSApplication.shared
let delegate = MainActor.assumeIsolated { AppDelegate() }
app.delegate = delegate
app.setActivationPolicy(.regular)
MainActor.assumeIsolated { app.mainMenu = MainMenu.make() }
app.run()
