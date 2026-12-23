import AppKit

/// Double-clicking the top strip fills the screen; doing it again restores the previous frame.
final class MainWindow: NSWindow {
    /// Default size as a share of the screen the app opens on.
    private static let screenShare = NSSize(width: 0.88, height: 0.83)
    private let topStripHeight: CGFloat = 32
    private var previousFrame: NSRect?

    static func defaultFrame(screen: NSRect, visible: NSRect) -> NSRect {
        let width = min((screen.width * screenShare.width).rounded(), visible.width)
        let height = min((screen.height * screenShare.height).rounded(), visible.height)
        return NSRect(x: (visible.midX - width / 2).rounded(), y: (visible.midY - height / 2).rounded(),
                      width: width, height: height)
    }

    init() {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 960, height: 600),
                   styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                   backing: .buffered, defer: false)
        title = "Mashinarium"
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        isReleasedWhenClosed = false
        level = .floating // TEMPORARY: keep above other apps while designing
        minSize = NSSize(width: 480, height: 320)
        if let screen = NSScreen.main {
            setFrame(Self.defaultFrame(screen: screen.frame, visible: screen.visibleFrame), display: false)
        }
    }

    override func sendEvent(_ event: NSEvent) {
        if event.type == .leftMouseDown, event.clickCount == 2, isInTopStrip(event.locationInWindow) {
            toggleFill()
            return // skip the system's own double-click action
        }
        super.sendEvent(event)
    }

    private func isInTopStrip(_ point: NSPoint) -> Bool {
        guard !styleMask.contains(.fullScreen), point.y >= frame.height - topStripHeight else { return false }
        let buttons: [NSWindow.ButtonType] = [.closeButton, .miniaturizeButton, .zoomButton]
        return !buttons.contains { kind in
            guard let button = standardWindowButton(kind) else { return false }
            return button.convert(button.bounds, to: nil).contains(point)
        }
    }

    private func toggleFill() {
        guard let screen else { return }
        let full = screen.visibleFrame
        if frame == full {
            let target = previousFrame ?? Self.defaultFrame(screen: screen.frame, visible: full)
            setFrame(target, display: true, animate: true)
        } else {
            previousFrame = frame
            setFrame(full, display: true, animate: true)
        }
    }
}
