import SwiftUI

struct RepoGrid: View {
    let repos: [Repo]
    var paging: Paging?
    let onOpen: (Repo) -> Void

    private let columns = [GridItem(.adaptive(minimum: 270), spacing: 14)]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 14) {
                Section {
                    ForEach(repos) { repo in
                        RepoTile(repo: repo) { onOpen(repo) }
                    }
                } footer: {
                    if let paging { PagingFooter(paging: paging) }
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
    }
}
