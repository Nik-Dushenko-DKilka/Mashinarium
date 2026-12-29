import SwiftUI

struct RootView: View {
    @State private var selection: SidebarItem = .discover
    @State private var gallery: ImageGallery?
    @StateObject private var apps: AppsStore

    @StateObject private var scans: ScanStore

    init(
        apps: @autoclosure @escaping @MainActor () -> AppsStore = AppsStore(),
        scans: @autoclosure @escaping @MainActor () -> ScanStore = ScanStore()
    ) {
        _apps = StateObject(wrappedValue: apps())
        _scans = StateObject(wrappedValue: scans())
    }

    var body: some View {
        HStack(spacing: 0) {
            Sidebar(selection: $selection)
                .frame(width: Theme.sidebarWidth)
            Rectangle()
                .fill(Theme.divider)
                .frame(width: 1)
            MainArea(selection: $selection)
        }
        .environment(\.openSettings) { selection = .settings }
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
                AppDialog(apps: apps, report: apps.offer.flatMap { scans.reports[$0.repo.id] })
                    .onAppear { if let repo = apps.offer?.repo { scans.loadReport(of: repo) } }
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.15), value: isCovered)
        .background(Theme.background)
        .ignoresSafeArea()
        .environmentObject(scans)
    }

    private var hasDialog: Bool { apps.offer != nil || apps.failure != nil }
    private var isCovered: Bool { gallery != nil || hasDialog }
}
