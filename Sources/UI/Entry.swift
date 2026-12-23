import AppKit
import SwiftUI

/// The host app looks this symbol up after loading each build of the UI.
@_cdecl("makeRootView")
public func makeRootView() -> UnsafeMutableRawPointer {
    let view = MainActor.assumeIsolated {
        let view = NSHostingView(rootView: RootView())
        view.sizingOptions = []  // the window decides its size, not the content
        return view
    }
    return Unmanaged.passRetained(view).toOpaque()
}
