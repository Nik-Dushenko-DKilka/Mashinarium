import AppKit

/// The menu bar. Without the Edit menu, copying and pasting would not work in text fields.
enum MainMenu {
    @MainActor static func make() -> NSMenu {
        let app = NSMenu()
        add("menu.hide", #selector(NSApplication.hide(_:)), "h", to: app)
        app.addItem(.separator())
        add("menu.quit", #selector(NSApplication.terminate(_:)), "q", to: app)

        let edit = NSMenu(title: NSLocalizedString("menu.edit", comment: ""))
        add("menu.undo", Selector(("undo:")), "z", to: edit)
        add("menu.redo", Selector(("redo:")), "Z", to: edit)
        edit.addItem(.separator())
        add("menu.cut", #selector(NSText.cut(_:)), "x", to: edit)
        add("menu.copy", #selector(NSText.copy(_:)), "c", to: edit)
        add("menu.paste", #selector(NSText.paste(_:)), "v", to: edit)
        add("menu.selectAll", #selector(NSText.selectAll(_:)), "a", to: edit)

        let window = NSMenu(title: NSLocalizedString("menu.window", comment: ""))
        add("menu.minimize", #selector(NSWindow.performMiniaturize(_:)), "m", to: window)
        add("menu.close", #selector(NSWindow.performClose(_:)), "w", to: window)

        let menu = NSMenu()
        for submenu in [app, edit, window] {
            let item = NSMenuItem()
            item.submenu = submenu
            menu.addItem(item)
        }
        return menu
    }

    @MainActor private static func add(_ title: String, _ action: Selector, _ key: String, to menu: NSMenu) {
        menu.addItem(withTitle: NSLocalizedString(title, comment: ""), action: action, keyEquivalent: key)
    }
}
