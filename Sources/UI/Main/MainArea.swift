import SwiftUI

struct MainArea: View {
    let selection: SidebarItem
    @StateObject private var popular = PopularStore()
    @State private var openedRepo: Repo?

    var body: some View {
        Group {
            switch selection {
            case .discover: discover
            case .search, .saved: Color.clear // not designed yet
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// The list stays alive under the page, so going back keeps its scroll position.
    private var discover: some View {
        ZStack {
            DiscoverView(store: popular) { openedRepo = $0 }
                .opacity(openedRepo == nil ? 1 : 0)
                .disabled(openedRepo != nil)
                .accessibilityHidden(openedRepo != nil)
            if let repo = openedRepo {
                RepoPageView(repo: repo) { openedRepo = nil }
                    .id(repo.id)
            }
        }
    }
}
