import AppKit
import Testing
@testable import Mashinarium

@MainActor
struct MainWindowTests {
    @Test func defaultSizeIsAShareOfTheScreen() {
        let frame = MainWindow.defaultFrame(
            screen: NSRect(x: 0, y: 0, width: 1000, height: 1000),
            visible: NSRect(x: 0, y: 50, width: 1000, height: 900))
        #expect(frame == NSRect(x: 60, y: 85, width: 880, height: 830))
    }

    @Test func defaultSizeFitsBesideTheDock() {
        let visible = NSRect(x: 200, y: 100, width: 800, height: 700)
        #expect(MainWindow.defaultFrame(screen: NSRect(x: 0, y: 0, width: 1000, height: 1000), visible: visible) == visible)
    }

    @Test func looksLikeAPlainAppWindow() {
        let window = MainWindow()
        #expect(window.titlebarAppearsTransparent && window.titleVisibility == .hidden && window.title == "Mashinarium")
        #expect(window.styleMask.isSuperset(of: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]))
        #expect(window.minSize == NSSize(width: 480, height: 320))
        #expect(window.level == .normal && !window.isReleasedWhenClosed)
    }

    private func click(_ window: NSWindow, _ point: NSPoint, count: Int = 2, type: NSEvent.EventType = .leftMouseDown) {
        window.sendEvent(
            NSEvent.mouseEvent(
                with: type, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: count, pressure: 1)!)
    }

    @Test(.enabled(if: NSScreen.main != nil)) func doubleClickOnTheTopFillsAndRestores() throws {
        let window = MainWindow()
        let screen = try #require(window.screen)
        let start = window.frame
        #expect(start == MainWindow.defaultFrame(screen: screen.frame, visible: screen.visibleFrame))
        func top() -> NSPoint { NSPoint(x: window.frame.width / 2, y: window.frame.height - 10) }

        click(window, NSPoint(x: 200, y: window.frame.height - 33))
        click(window, top(), type: .leftMouseUp)
        #expect(window.frame == start, "only the strip at the top reacts")
        click(window, top())
        #expect(window.frame == screen.visibleFrame)
        click(window, top())
        #expect(window.frame == start)

        window.setFrame(screen.visibleFrame, display: false)  // filled by hand, so there is nothing to restore
        let fresh = MainWindow()
        fresh.setFrame(screen.visibleFrame, display: false)
        click(fresh, NSPoint(x: fresh.frame.width / 2, y: fresh.frame.height - 10))
        #expect(fresh.frame == start)
    }

    @Test(.enabled(if: NSScreen.main != nil)) func theWindowButtonsKeepTheirOwnClicks() throws {
        let window = MainWindow()
        let start = window.frame
        window.contentView = NSView()  // clicks go nowhere
        let button = try #require(window.standardWindowButton(.miniaturizeButton))
        button.isEnabled = false
        let frame = button.convert(button.bounds, to: nil)
        click(window, NSPoint(x: frame.midX, y: frame.midY))
        #expect(window.frame == start)
    }

    @Test(.enabled(if: NSScreen.main != nil)) func restoresTheSizeThePersonChose() throws {
        let window = MainWindow()
        let screen = try #require(window.screen)
        let own = NSRect(x: screen.visibleFrame.minX + 40, y: screen.visibleFrame.minY + 40, width: 700, height: 500)
        window.setFrame(own, display: false)
        for expected in [screen.visibleFrame, own] {
            click(window, NSPoint(x: window.frame.width / 2, y: window.frame.height - 10))
            #expect(window.frame == expected)
        }
    }

    @Test func otherEventsReachTheContent() {
        final class Probe: NSView {
            var keys = ""
            override var acceptsFirstResponder: Bool { true }
            override func keyDown(with event: NSEvent) { keys += event.characters ?? "" }
        }
        let window = MainWindow(), probe = Probe()
        window.contentView = probe
        window.makeFirstResponder(probe)
        window.sendEvent(
            NSEvent.keyEvent(
                with: .keyDown, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: window.windowNumber, context: nil, characters: "a", charactersIgnoringModifiers: "a",
                isARepeat: false, keyCode: 0)!)
        #expect(probe.keys == "a")
    }
}
