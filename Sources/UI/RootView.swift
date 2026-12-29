import SwiftUI

struct RootView: View {
    @State private var selection: SidebarItem = .discover
    /// Each menu section remembers its own open project.
    @State private var opened: [SidebarItem: Repo] = [:]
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
            MainArea(selection: $selection, opened: $opened)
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
                AppDialog(apps: apps, scans: scans, onCheck: check).transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.15), value: isCovered)
        .background(Theme.background)
        .ignoresSafeArea()
        .environmentObject(scans)
    }

    /// Shows the project's page, where the check reports its progress.
    private func check(_ repo: Repo) {
        if selection == .settings { selection = .discover }
        opened[selection] = repo
        scans.scan(repo)
    }

    private var hasDialog: Bool { apps.offer != nil || apps.failure != nil }
    private var isCovered: Bool { gallery != nil || hasDialog }
}
