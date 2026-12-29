import SwiftUI

struct RootView: View {
    @State private var selection: SidebarItem = .discover
    @State private var gallery: ImageGallery?
    @StateObject private var apps: AppsStore

    init(apps: @autoclosure @escaping @MainActor () -> AppsStore = AppsStore()) { _apps = StateObject(wrappedValue: apps()) }

    var body: some View {
        HStack(spacing: 0) {
            Sidebar(selection: $selection)
                .frame(width: Theme.sidebarWidth)
            Rectangle()
                .fill(Theme.divider)
                .frame(width: 1)
            MainArea(selection: $selection)
        }
        .environment(\.openGallery) { gallery = $0 }
        .environmentObject(apps)
        // Everything below rests, so Esc closes what is on top and not the project.
        .disabled(isCovered)
        .accessibilityElement(children: isCovered ? .ignore : .contain)
        .overlay {
            if let gallery {
                ImageViewer(gallery: gallery) { self.gallery = nil }
                    .transition(.opacity)
            } else if hasDialog {
                AppDialog(apps: apps).transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.15), value: isCovered)
        .background(Theme.background)
        .ignoresSafeArea()
    }

    private var hasDialog: Bool { apps.offer != nil || apps.failure != nil }
    private var isCovered: Bool { gallery != nil || hasDialog }
}
