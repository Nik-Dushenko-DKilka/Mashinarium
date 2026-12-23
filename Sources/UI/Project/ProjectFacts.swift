import SwiftUI

struct ProjectFacts: View {
    let repo: Repo
    let details: ProjectDetails?

    var body: some View {
        ProjectSection(title: "project.details") {
            VStack(alignment: .leading, spacing: 12) {
                fact("project.author") { Link(repo.owner.login, destination: repo.owner.htmlUrl) }
                if let url = repo.websiteURL {
                    fact("project.website") { Link(url.host() ?? url.absoluteString, destination: url) }
                }
                fact("project.license") { license }
                fact("project.activity") { Text(repo.pushedAt.formatted(.relative(presentation: .named))) }
                fact("project.created") { Text(repo.createdAt.formatted(date: .long, time: .omitted)) }
                if let details { fact("project.release") { release(details.release) } }
            }
        }
    }

    private func fact(_ title: LocalizedStringKey, @ViewBuilder value: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.system(size: 12)).foregroundStyle(Theme.light)
            value().font(.system(size: 13)).foregroundStyle(Theme.text).tint(Theme.text).lineLimit(2)
        }
    }

    private var license: Text {
        switch repo.license {
        case nil: Text("project.licenseMissing")
        case let license? where license.spdxId == nil || license.spdxId == "NOASSERTION": Text("project.licenseOther")
        case let license?: Text(license.name)
        }
    }

    private func release(_ release: Release?) -> Text {
        guard let release else { return Text("project.releaseMissing") }
        guard let date = release.publishedAt else { return Text(release.tagName) }
        return Text("\(release.tagName), \(date.formatted(date: .abbreviated, time: .omitted))" as String)
    }
}
