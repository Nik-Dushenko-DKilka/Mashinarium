import AppKit
import Testing
@testable import Mashinarium

@MainActor
struct MainMenuTests {
    @Test func editingShortcutsReachTheTextField() {
        let items = MainMenu.make().items.flatMap { $0.submenu?.items ?? [] }.filter { !$0.isSeparatorItem }
        let shortcuts = Dictionary(uniqueKeysWithValues: items.map { ($0.keyEquivalent, $0.action.map(NSStringFromSelector) ?? "") })
        #expect(
            shortcuts == [
                "h": "hide:", "q": "terminate:", "z": "undo:", "Z": "redo:", "x": "cut:", "c": "copy:", "v": "paste:",
                "a": "selectAll:", "m": "performMiniaturize:", "w": "performClose:",
            ])
        #expect(items.allSatisfy { $0.target == nil }, "the focused field answers, whichever it is")
        #expect(!items.contains { $0.title.hasPrefix("menu.") }, "every title is translated")
    }
}
