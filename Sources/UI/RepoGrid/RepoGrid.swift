import SwiftUI

struct RepoGrid: View {
    let repos: [Repo]
    let onOpen: (Repo) -> Void

    private let columns = [GridItem(.adaptive(minimum: 270), spacing: 14)]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(repos) { repo in
                    RepoTile(repo: repo) { onOpen(repo) }
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
    }
}
