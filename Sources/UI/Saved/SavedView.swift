import SwiftUI

struct SavedView: View {
    let onOpen: (Repo) -> Void
    @EnvironmentObject private var saved: SavedStore

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("sidebar.saved")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(Theme.text)
                .padding(.horizontal, 24)
                .padding(.bottom, 14)
            if saved.repos.isEmpty {
                emptyState
            } else {
                RepoList(repos: saved.repos, onOpen: onOpen)
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .padding(.top, Theme.titleBarHeight)
    }

    private var emptyState: some View {
        VStack(spacing: 6) {
            Text("saved.empty").font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.text)
            Text("saved.hint").font(.system(size: 13)).foregroundStyle(Theme.light)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
