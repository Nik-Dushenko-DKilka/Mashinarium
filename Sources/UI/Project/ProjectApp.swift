import SwiftUI

/// Installing, starting and deleting the project's app, and checking the project.
struct ProjectApp: View {
    let repo: Repo
    let details: ProjectDetails?
    @EnvironmentObject private var apps: AppsStore
    @EnvironmentObject private var scans: ScanStore

    var body: some View {
        let app = apps.app(of: repo)
        HStack(spacing: 12) {
            if let work = apps.work[repo.id] {
                WorkRing(work: work).foregroundStyle(Theme.green).accessibilityHidden(true)
                status(of: work).monospacedDigit().foregroundStyle(Theme.text)
                ActionButton(title: "app.stop") { apps.stop(repo) }
            } else if app != nil || !isKnownToHaveNoApp {
                ActionButton(title: app == nil ? "app.install" : "project.run", icon: app == nil ? "arrow.down" : "play.fill", isMain: true)
                {
                    apps.run(repo)
                }
            }
            if scans.work[repo.id] == nil {
                ActionButton(title: "scan.start", icon: "checkmark.shield") { scans.scan(repo) }
            }
            if apps.work[repo.id] == nil {
                if let app {
                    Text("app.version \(app.version)").foregroundStyle(Theme.light)
                    IconButton(icon: "trash", title: "app.delete") { apps.delete(repo) }.pointer(.hand)
                } else if isKnownToHaveNoApp {
                    Text("app.none").foregroundStyle(Theme.light).lineLimit(2)
                }
            }
        }
        .font(.system(size: 13))
        .frame(height: 32)
    }

    /// Pages cached by an earlier version do not list the files, so there the button stays.
    private var isKnownToHaveNoApp: Bool {
        guard let details else { return false }
        guard let release = details.release else { return true }
        return release.assets != nil && release.macApp() == nil
    }

    private func status(of work: AppsStore.Work) -> Text {
        switch work {
        case .looking: Text("app.looking")
        case .downloading(let part): Text("app.downloading \(part.formatted(.percent.precision(.fractionLength(0))))")
        case .unpacking: Text("app.unpacking")
        }
    }
}
