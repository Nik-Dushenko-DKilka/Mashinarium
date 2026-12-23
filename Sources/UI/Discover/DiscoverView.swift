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
                list
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .padding(.top, Theme.titleBarHeight)
        .task { await store.refreshIfStale() }
    }

    private var list: some View {
        ScrollView {
            LazyVStack(spacing: 2) {
                ForEach(Array(store.repos.enumerated()), id: \.element.id) { index, repo in
                    RepoRow(rank: index + 1, repo: repo) { onOpen(repo) }
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 14)
        }
    }

    @ViewBuilder private var emptyState: some View {
        if store.isLoading {
            ProgressView().controlSize(.small)
        } else if store.error == nil {
            Text("discover.empty").foregroundStyle(Theme.light)
        }
    }
}
