import SwiftUI

struct SearchView: View {
    @ObservedObject var store: SearchStore
    let onOpen: (Repo) -> Void

    var body: some View {
        VStack(spacing: 0) {
            SearchField(text: $store.text, isLoading: store.isLoading)
            SearchFilterBar(filters: $store.filters, order: $store.order)
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
            if let results = store.results, !results.repos.isEmpty {
                RepoGrid(repos: results.repos, paging: paging(results), onOpen: onOpen)
                    .id(results.query)  // new results start from the top
            } else if store.results == nil, !store.isLoading, store.error == nil, !store.recent.items.isEmpty {
                RecentSearchList(items: store.recent.items, onChoose: { store.text = $0 }, onClear: store.clearRecent)
            } else {
                message
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.light)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .padding(.top, Theme.titleBarHeight)
    }

    @ViewBuilder private var message: some View {
        if let error = store.error {
            ErrorRow(error: error, retry: store.retry)
        } else if store.isLoading {
            Color.clear  // the field already shows the progress
        } else if store.results != nil {
            VStack(spacing: 12) {
                Text("search.empty")
                if !store.filters.isEmpty {
                    Button("search.withoutFilters") { store.filters = SearchFilters() }.font(.system(size: 12))
                }
            }
        } else {
            Text("search.hint")
        }
    }

    private func paging(_ results: SearchStore.Results) -> Paging {
        Paging(
            page: results.page, hasMore: results.hasMore, isPaused: store.isLoading, error: store.moreError,
            loadMore: store.loadMore)
    }
}
