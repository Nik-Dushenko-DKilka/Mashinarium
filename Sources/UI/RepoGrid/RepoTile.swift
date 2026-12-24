import SwiftUI

/// A project preview; all tiles share one height.
struct RepoTile: View {
    let repo: Repo
    let action: () -> Void
    @EnvironmentObject private var apps: AppsStore
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                heading
                    .padding(.trailing, showsRunButton ? RunButton.size + 10 : 0)
                Text(repo.description ?? "")
                    .foregroundStyle(Theme.text.opacity(0.8))
                    .lineLimit(5)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Label(repo.stargazersCount.formatted(), systemImage: "star")
                    .monospacedDigit()
                    .foregroundStyle(Theme.light)
                    .frame(height: 20)
            }
            .font(.system(size: 13))
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: 218)
            .background(Theme.dark.opacity(isHovered ? 0.6 : 0.35), in: shape)
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .help(Text(verbatim: repo.description ?? repo.name))
        .overlay(alignment: .topTrailing) {
            if showsRunButton {
                RunButton(repo: repo)
                    .padding(.top, 21.5)  // centered on the avatar
                    .padding(.trailing, 16)
                    .transition(.opacity)
            }
        }
        .overlay(alignment: .bottomTrailing) {
            SaveButton(repo: repo).padding(12)
        }
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.2)) { isHovered = hovering }
        }
    }

    /// The progress stays visible when the pointer moves on.
    private var showsRunButton: Bool { isHovered || apps.work[repo.id] != nil }

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: 14) }

    private var heading: some View {
        HStack(spacing: 12) {
            Avatar(url: repo.owner.avatarUrl, size: 40)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(repo.name)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.text)
                    if repo.isAdult { AdultBadge() }
                }
                Text([repo.owner.login, repo.language].compactMap { $0 }.joined(separator: ", "))
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.light)
            }
            .lineLimit(1)
        }
    }
}
