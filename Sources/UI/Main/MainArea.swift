import SwiftUI

struct MainArea: View {
    @Binding var selection: SidebarItem
    @StateObject private var popular = PopularStore()
    @StateObject private var search = SearchStore()
    @StateObject private var saved = SavedStore()
    /// Each menu section remembers its own open project.
    @State private var opened: [SidebarItem: Repo] = [:]

    var body: some View {
        Group {
            switch selection {
            case .discover: withProjectPage { DiscoverView(store: popular, onSearch: { selection = .search }, onOpen: open) }
            case .saved: withProjectPage { SavedView(onOpen: open) }
            case .settings: SettingsView()
            case .search: withProjectPage { SearchView(store: search, onOpen: open) }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .environmentObject(saved)
    }

    private func showSearch(for text: String) {
        search.search(for: text)
        opened[.search] = nil  // the results, not a project opened there before
        selection = .search
    }

    private func open(_ repo: Repo) { opened[selection] = repo }

    /// The list stays alive under the page, so going back keeps its scroll position.
    private func withProjectPage(@ViewBuilder list: () -> some View) -> some View {
        let repo = opened[selection]
        return ZStack {
            list()
                .opacity(repo == nil ? 1 : 0)
                .disabled(repo != nil)
                .accessibilityHidden(repo != nil)
            if let repo {
                ProjectView(repo: repo, onSearch: showSearch) { opened[selection] = nil }
                    .id(repo.id)
            }
        }
    }
}
