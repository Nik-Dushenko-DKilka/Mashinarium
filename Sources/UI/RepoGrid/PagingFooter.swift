import SwiftUI

/// Tells the project grid how to continue past its last item.
struct Paging {
    let page: Int
    let hasMore: Bool
    /// While the list itself is being replaced, nothing is added to it.
    var isPaused = false
    let error: GitHubError?
    let loadMore: () -> Void
}

/// Sits after the last project and asks for the next page once it scrolls into view.
struct PagingFooter: View {
    let paging: Paging

    var body: some View {
        Group {
            if let error = paging.error {
                ErrorRow(error: error, retry: paging.loadMore)
            } else if !paging.hasMore {
                Text("list.end").font(.system(size: 12)).foregroundStyle(Theme.light)
            } else {
                ProgressView().controlSize(.small)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 44)
        // The footer exists from the start, so only its position tells when the list has ended.
        .onGeometryChange(for: Bool.self) { geometry in
            guard let visible = geometry.bounds(of: .scrollView) else { return false }
            return visible.intersects(CGRect(origin: .zero, size: geometry.size))
        } action: { isVisible in
            if isVisible, paging.hasMore, !paging.isPaused, paging.error == nil { paging.loadMore() }
        }
        // A new page brings a new footer below it, which loads nothing until it is on screen itself.
        // The end of a pause brings one too, so a page skipped meanwhile is asked for again.
        .id("\(paging.page) \(paging.isPaused)")
    }
}
