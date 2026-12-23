import SwiftUI

struct RepoPageView: View {
    let repo: Repo
    let onClose: () -> Void
    @StateObject private var page: WebPage
    @Environment(\.openURL) private var openURL

    init(repo: Repo, onClose: @escaping () -> Void) {
        self.repo = repo
        self.onClose = onClose
        _page = StateObject(wrappedValue: WebPage(url: repo.htmlUrl))
    }

    var body: some View {
        VStack(spacing: 0) {
            toolbar
            Rectangle().fill(Theme.divider).frame(height: 1)
            if page.hasFailed {
                failure
            } else {
                WebView(page: page)
            }
        }
        .padding(.top, Theme.titleBarHeight)
        .background(Theme.background)
    }

    private var toolbar: some View {
        HStack(spacing: 10) {
            IconButton(icon: "chevron.left", title: "repo.back", action: onClose)
                .keyboardShortcut(.cancelAction)
            Text("\(Text(repo.owner.login + " / ").foregroundStyle(Theme.light))\(Text(repo.name).foregroundStyle(Theme.text))")
                .font(.system(size: 13, weight: .medium))
                .lineLimit(1)
            if page.isLoading { ProgressView().controlSize(.small) }
            Spacer(minLength: 12)
            IconButton(icon: "safari", title: "repo.openInBrowser") { openURL(page.currentURL) }
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 10)
    }

    private var failure: some View {
        VStack(spacing: 12) {
            Text("error.page").foregroundStyle(Theme.text)
            Button("repo.retry") { page.load() }
        }
        .font(.system(size: 13))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
