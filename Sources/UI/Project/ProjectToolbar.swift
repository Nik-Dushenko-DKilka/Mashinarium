import SwiftUI

struct ProjectToolbar: View {
    let repo: Repo
    let isLoading: Bool
    let onClose: () -> Void
    @Environment(\.openURL) private var openURL

    var body: some View {
        HStack(spacing: 10) {
            IconButton(icon: "chevron.left", title: "project.back", action: onClose)
                .keyboardShortcut(.cancelAction)
            if isLoading { ProgressView().controlSize(.small) }
            Spacer()
            SaveButton(repo: repo)
            IconButton(icon: "arrow.up.right.square", title: "project.openOnGitHub") { openURL(repo.htmlUrl) }
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 10)
    }
}
