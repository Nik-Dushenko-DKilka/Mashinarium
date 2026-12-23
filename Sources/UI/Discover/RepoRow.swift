import SwiftUI

struct RepoRow: View {
    let rank: Int
    let repo: Repo
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 12) {
                Text(rank.formatted())
                    .monospacedDigit()
                    .foregroundStyle(Theme.light)
                    .frame(width: 20, alignment: .trailing)
                avatar
                details
                Spacer(minLength: 16)
                Label(repo.stargazersCount.formatted(), systemImage: "star")
                    .monospacedDigit()
                    .foregroundStyle(Theme.light)
            }
            .font(.system(size: 13))
            .padding(10)
            .background(Theme.rowFill(selected: false, hovered: isHovered),
                        in: RoundedRectangle(cornerRadius: 7))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }

    private var avatar: some View {
        AsyncImage(url: repo.owner.avatarUrl.appending(queryItems: [.init(name: "s", value: "72")])) {
            $0.resizable()
        } placeholder: {
            Theme.dark
        }
        .frame(width: 36, height: 36)
        .clipShape(RoundedRectangle(cornerRadius: 7))
        .accessibilityHidden(true)
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(repo.name)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.text)
                .lineLimit(1)
            Text([repo.owner.login, repo.language].compactMap { $0 }.joined(separator: ", "))
                .font(.system(size: 12))
                .foregroundStyle(Theme.light)
                .lineLimit(1)
            if let description = repo.description, !description.isEmpty {
                Text(description)
                    .foregroundStyle(Theme.text.opacity(0.8))
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .padding(.top, 2)
            }
        }
    }
}
