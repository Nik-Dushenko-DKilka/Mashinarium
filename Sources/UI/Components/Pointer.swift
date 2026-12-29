import SwiftUI

/// The shape the mouse pointer takes over a view.
enum Pointer {
    case hand, zoomIn
}

extension View {
    func pointer(_ pointer: Pointer) -> some View { modifier(PointerModifier(pointer: pointer)) }
}

private struct PointerModifier: ViewModifier {
    let pointer: Pointer

    func body(content: Content) -> some View {
        if #available(macOS 15, *) {
            content.pointerStyle(pointer == .hand ? .link : .zoomIn)
        } else {
            // macOS 14 has no magnifier of its own, so the hand stands in for it.
            content.onContinuousHover { phase in
                if case .active = phase { NSCursor.pointingHand.set() } else { NSCursor.arrow.set() }
            }
        }
    }
}
