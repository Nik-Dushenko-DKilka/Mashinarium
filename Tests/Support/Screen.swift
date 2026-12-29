import AppKit
import SwiftUI
import Testing
@testable import Mashinarium

/// Puts a view into a window that nobody sees and uses it the way a person would.
@MainActor
final class Screen {
    let window: NSWindow
    private(set) var openedLinks: [URL] = []

    init(_ content: some View, width: CGFloat = 1294, height: CGFloat = 793, language: String = "en") {
        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: width, height: height),
            styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let scans = ScanStore(claude: ClaudeCode(candidates: []))  // the tests never start the real one
        let view =
            content
            .environmentObject(AppsStore(open: { _ in }))  // a view may bring its own
            .environmentObject(scans)
            .environment(\.locale, Locale(identifier: language))
            .environment(
                \.openURL,
                OpenURLAction { [weak self] in
                    self?.openedLinks.append($0); return .handled
                })
        let host = NSHostingView(rootView: view)
        host.sizingOptions = []  // the window keeps the size the test asks for
        window.contentView = host
    }

    /// Hosts the view exactly as the app does.
    init(hosting view: NSView) {
        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1294, height: 793),
            styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = view
    }

    func close() { window.contentView = nil; window.close() }

    // MARK: Reading

    struct Element {
        fileprivate let node: NSObject
        let role, text, help: String
        var isEnabled: Bool { node.flag("accessibilityEnabled") }
        var isSelected: Bool { node.flag("accessibilitySelected") }
        @MainActor var frame: NSRect { (node.value(forKey: "accessibilityFrame") as? NSValue)?.rectValue ?? .zero }
    }

    var elements: [Element] {
        var result: [Element] = []
        func visit(_ node: NSObject) {
            let text = node.ask("accessibilityLabel") as? String ?? node.ask("accessibilityValue") as? String ?? ""
            result.append(
                Element(
                    node: node, role: node.ask("accessibilityRole") as? String ?? "", text: text,
                    help: node.ask("accessibilityHelp") as? String ?? ""))
            for case let child as NSObject in node.ask("accessibilityChildren") as? [Any] ?? [] { visit(child) }
        }
        visit(window.contentView!)
        return result
    }

    var texts: [String] { elements.map(\.text).filter { !$0.isEmpty } }

    /// Whether some element shows this text, alone or within a longer label.
    func shows(_ text: String) -> Bool { texts.contains { $0.contains(text) } }

    func element(_ text: String) -> Element? {
        let all = elements
        return all.first { $0.text == text } ?? all.first { $0.text.contains(text) }
    }

    func button(_ text: String) -> Element? { elements.first { $0.role == "AXButton" && $0.text == text } }

    func waitFor(_ text: String, at location: SourceLocation = #_sourceLocation) async {
        await eventually("“\(text)” appears", at: location) { shows(text) }
    }

    func waitUntilGone(_ text: String, at location: SourceLocation = #_sourceLocation) async {
        await eventually("“\(text)” disappears", at: location) { !shows(text) }
    }

    // MARK: Acting

    func press(_ text: String, at location: SourceLocation = #_sourceLocation) async {
        await waitFor(text, at: location)
        let target =
            elements.first { $0.text == text && ["AXButton", "AXLink"].contains($0.role) }
            ?? elements.first { $0.text.contains(text) && ["AXButton", "AXLink"].contains($0.role) }
        guard let target else { Issue.record("“\(text)” cannot be pressed", sourceLocation: location); return }
        _ = target.node.perform(NSSelectorFromString("accessibilityPerformPress"))
        await settle()
    }

    private func center(_ text: String) -> NSPoint? {
        guard let frame = element(text)?.frame else { return nil }
        return window.convertPoint(fromScreen: NSPoint(x: frame.midX, y: frame.midY))
    }

    /// A real mouse click in the middle of an element.
    func click(_ text: String) async throws { try await click(at: #require(center(text))) }

    /// Counted from the top left corner.
    func click(x: CGFloat, y: CGFloat) async throws {
        try await click(at: NSPoint(x: x, y: window.contentView!.bounds.height - y))
    }

    private func click(at point: NSPoint) async throws {
        // Only a window on the screen accepts clicks, so it is there for a moment, fully transparent.
        window.alphaValue = 0
        window.ignoresMouseEvents = true
        window.collectionBehavior = [.transient, .ignoresCycle]
        window.orderBack(nil)
        defer { window.orderOut(nil) }
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            window.sendEvent(
                NSEvent.mouseEvent(
                    with: type, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                    windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!)
            try await Task.sleep(for: .milliseconds(40))
        }
        await settle()
    }

    enum Key {
        case escape, left, right
        fileprivate var event: (character: String, code: UInt16, flags: NSEvent.ModifierFlags) {
            switch self {
            case .escape: ("\u{1b}", 53, [])
            case .left: ("\u{F702}", 123, [.numericPad, .function])
            case .right: ("\u{F703}", 124, [.numericPad, .function])
            }
        }
    }

    func pressEscape() async { await press(.escape) }

    func press(_ key: Key) async {
        let event = NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: key.event.flags, timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: window.windowNumber, context: nil, characters: key.event.character,
            charactersIgnoringModifiers: key.event.character, isARepeat: false, keyCode: key.event.code)!
        _ = window.performKeyEquivalent(with: event)
        await settle()
    }

    /// Moves an imaginary pointer; the real one stays where it is.
    func hover(_ text: String) async throws {
        try await Task.sleep(for: .milliseconds(150))  // a new view needs a moment before it notices the pointer
        try await movePointer(to: #require(center(text)))
    }
    func moveAway() async throws { try await movePointer(to: NSPoint(x: 2, y: 2)) }

    private func movePointer(to point: NSPoint) async throws {
        func areas(_ view: NSView) -> [NSTrackingArea] { view.trackingAreas + view.subviews.flatMap(areas) }
        for area in areas(window.contentView!) {
            func event(_ type: NSEvent.EventType, _ point: NSPoint) -> NSEvent {
                NSEvent.enterExitEvent(
                    with: type, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                    windowNumber: window.windowNumber, context: nil, eventNumber: 0,
                    trackingNumber: unsafeBitCast(area, to: Int.self), userData: nil)!
            }
            let owner = area.owner as? NSResponder
            owner?.mouseExited(with: event(.mouseExited, NSPoint(x: -1, y: -1)))
            owner?.mouseEntered(with: event(.mouseEntered, point))
        }
        try await Task.sleep(for: .milliseconds(300))  // the hover animation takes 0.2 s
    }

    func scrollToEnd() async {
        func find(_ view: NSView) -> NSScrollView? { (view as? NSScrollView) ?? view.subviews.lazy.compactMap(find).first }
        guard let scroll = find(window.contentView!), let document = scroll.documentView else { return }
        let bottom = document.isFlipped ? max(0, document.frame.height - scroll.contentView.bounds.height) : 0
        scroll.contentView.scroll(to: NSPoint(x: 0, y: bottom))
        scroll.reflectScrolledClipView(scroll.contentView)
        await settle()
    }

    func picture() -> NSBitmapImageRep {
        let view = window.contentView!
        let picture = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
        view.cacheDisplay(in: view.bounds, to: picture)
        return picture
    }

    /// The color of one point, counted from the top left corner, as 0–255 sRGB values.
    func color(x: Int, y: Int) -> [Int] {
        let image = picture().cgImage!
        let scale = image.width / Int(window.contentView!.bounds.width)
        var pixel = [UInt8](repeating: 0, count: 4)
        let context = CGContext(
            data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.draw(image, in: CGRect(x: -x * scale, y: y * scale - image.height + 1, width: image.width, height: image.height))
        return pixel.prefix(3).map(Int.init)
    }
}

private extension NSObject {
    /// SwiftUI's nodes answer the accessibility questions without adopting the Swift protocol.
    func ask(_ question: String) -> Any? {
        let selector = NSSelectorFromString(question)
        return responds(to: selector) ? perform(selector)?.takeUnretainedValue() : nil
    }
    func flag(_ name: String) -> Bool {
        responds(to: NSSelectorFromString("is" + name.prefix(1).uppercased() + name.dropFirst())) && value(forKey: name) as? Bool == true
    }
}
