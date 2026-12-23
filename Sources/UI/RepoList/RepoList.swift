import SwiftUI

struct RepoList: View {
    let repos: [Repo]
    let onOpen: (Repo) -> Void

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 2) {
                ForEach(repos) { repo in
                    RepoRow(repo: repo) { onOpen(repo) }
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 14)
        }
    }
}
