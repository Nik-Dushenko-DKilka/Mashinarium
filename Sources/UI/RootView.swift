import SwiftUI

struct RootView: View {
    @State private var selection: SidebarItem = .discover
    @State private var gallery: ImageGallery?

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
        // Everything below the viewer rests, so Esc closes the viewer and not the project.
        .disabled(gallery != nil)
        .accessibilityElement(children: gallery == nil ? .contain : .ignore)
        .overlay {
            if let gallery {
                ImageViewer(gallery: gallery) { self.gallery = nil }
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.15), value: gallery == nil)
        .background(Theme.background)
        .ignoresSafeArea()
    }
}
