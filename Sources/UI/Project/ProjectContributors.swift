import SwiftUI

struct ProjectContributors: View {
    let people: [Contributor]
    let total: Int

    var body: some View {
        ProjectSection(title: "project.contributors", count: countText) {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(people, content: row)
            }
        }
    }

    /// GitHub returns at most 100 people per request.
    private var countText: String {
        total >= GitHubClient.maxContributors ? "\(GitHubClient.maxContributors)+" : total.formatted()
    }

    private func row(_ person: Contributor) -> some View {
        Link(destination: person.htmlUrl) {
            HStack(spacing: 10) {
                Avatar(url: person.avatarUrl, size: 30)
                VStack(alignment: .leading, spacing: 1) {
                    Text(person.login).font(.system(size: 13)).foregroundStyle(Theme.text)
                    Text("project.commits \(person.contributions)").font(.system(size: 12)).foregroundStyle(Theme.light)
                }
                .lineLimit(1)
            }
        }
    }
}
