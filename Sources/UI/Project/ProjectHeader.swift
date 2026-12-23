import SwiftUI

struct ProjectHeader: View {
    let repo: Repo

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 16) {
                Avatar(url: repo.owner.avatarUrl, size: 60)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 10) {
                        Text(repo.name)
                            .font(.system(size: 26, weight: .semibold))
                            .foregroundStyle(Theme.text)
                        if repo.isAdult { AdultBadge() }
                    }
                    Text(repo.owner.login)
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.light)
                }
                .lineLimit(1)
            }
            if let description = repo.description {
                Text(description)
                    .font(.system(size: 15))
                    .foregroundStyle(Theme.text)
                    .textSelection(.enabled)
            }
            if repo.archived {
                Label("project.archived", systemImage: "archivebox")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.light)
            }
            if let topics = repo.topics, !topics.isEmpty {
                Text(topics.prefix(8).map { "#" + $0 }.joined(separator: "  "))
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.light)
            }
        }
    }
}
