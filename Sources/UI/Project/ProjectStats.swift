import SwiftUI

struct ProjectStats: View {
    let repo: Repo
    let watchers: Int?

    var body: some View {
        HStack(spacing: 0) {
            stat("project.stars", repo.stargazersCount)
            stat("project.forks", repo.forksCount)
            stat("project.watching", watchers)
            stat("project.issues", repo.openIssuesCount)
        }
        .padding(.vertical, 14)
        .background(Theme.dark.opacity(0.35), in: RoundedRectangle(cornerRadius: 10))
    }

    private func stat(_ title: LocalizedStringKey, _ value: Int?) -> some View {
        VStack(spacing: 3) {
            Text(value?.formatted() ?? "–")
                .font(.system(size: 18, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(Theme.text)
            Text(title)
                .font(.system(size: 12))
                .foregroundStyle(Theme.light)
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}
