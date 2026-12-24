import SwiftUI

struct ProjectView: View {
    let repo: Repo
    let onSearch: (String) -> Void
    let onClose: () -> Void
    @StateObject private var store: ProjectStore

    init(repo: Repo, onSearch: @escaping (String) -> Void, onClose: @escaping () -> Void) {
        self.repo = repo
        self.onSearch = onSearch
        self.onClose = onClose
        _store = StateObject(wrappedValue: ProjectStore(repo: repo))
    }

    var body: some View {
        VStack(spacing: 0) {
            ProjectToolbar(repo: repo, isLoading: store.isLoading, onClose: onClose)
            GeometryReader { geometry in
                ScrollView {
                    content(isWide: geometry.size.width >= 720)
                        .frame(maxWidth: 980)
                        .padding(.horizontal, 24)
                        .padding(.bottom, 32)
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(.top, Theme.titleBarHeight)
        .background(Theme.background)
        .task { await store.load() }
    }

    private func content(isWide: Bool) -> some View {
        VStack(alignment: .leading, spacing: 24) {
            ProjectHeader(repo: repo, onSearch: onSearch)
            ProjectApp(repo: repo, details: store.details)
            ProjectStats(repo: repo, watchers: store.details?.watchersCount)
            if let error = store.error { notice(for: error) }
            if isWide {
                HStack(alignment: .top, spacing: 36) {
                    main
                    side.frame(width: 260)
                }
            } else {
                main
                side
            }
        }
    }

    private var main: some View {
        VStack(alignment: .leading, spacing: 28) {
            ProjectSecurity(repo: repo)
            ProjectAbout(readme: store.details?.readme, hasDescription: repo.description != nil)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var side: some View {
        VStack(alignment: .leading, spacing: 28) {
            ProjectFacts(repo: repo, details: store.details)
            if let details = store.details {
                if !details.languages.isEmpty { ProjectLanguages(languages: details.languages) }
                if !details.contributors.isEmpty {
                    ProjectContributors(people: details.contributors, total: details.contributorsCount)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func notice(for error: GitHubError) -> some View {
        HStack(spacing: 12) {
            Label(error == .rateLimited ? "error.rateLimited" : "error.project", systemImage: "exclamationmark.triangle")
            Button("project.retry") { Task { await store.load() } }
        }
        .font(.system(size: 12))
        .foregroundStyle(Theme.text)
    }
}
