import SwiftUI

struct DiscoverView: View {
    @ObservedObject var store: PopularStore
    let onOpen: (Repo) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            DiscoverHeader(store: store)
            if store.repos.isEmpty {
                emptyState
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                RepoGrid(repos: store.repos, paging: paging, onOpen: onOpen)
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .padding(.top, Theme.titleBarHeight)
        .task { await store.refreshIfStale() }
    }

    private var paging: Paging? {
        guard store.hasMore else { return nil }
        return Paging(page: store.page, error: store.moreError, loadMore: store.loadMore)
    }

    @ViewBuilder private var emptyState: some View {
        if store.isLoading {
            ProgressView().controlSize(.small)
        } else if store.error == nil {
            Text("discover.empty").foregroundStyle(Theme.light)
        }
    }
}
