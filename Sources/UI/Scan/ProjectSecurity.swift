import SwiftUI

/// The progress of a check and the result of the last one.
struct ProjectSecurity: View {
    let repo: Repo
    @EnvironmentObject private var scans: ScanStore
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        let report = scans.reports[repo.id]
        ProjectSection(title: "scan.title") {
            VStack(alignment: .leading, spacing: 14) {
                if let report {
                    if scans.unchanged.contains(repo.id) { Text("scan.unchanged").foregroundStyle(Theme.light).lineSpacing(3) }
                    if scans.outdated.contains(repo.id) { Text("scan.outdated").foregroundStyle(Theme.amber).lineSpacing(3) }
                    ScanReportView(report: report)
                }
                if let work = scans.work[repo.id] {
                    HStack(spacing: 12) {
                        ProgressView().controlSize(.small)
                        status(of: work)
                        ActionButton(title: "app.stop") { scans.stop(repo) }
                    }
                } else {
                    if let error = scans.errors[repo.id] { Self.message(for: error).lineSpacing(3) }
                    if report == nil { Text("scan.hint").foregroundStyle(Theme.light).lineSpacing(3) }
                    if [.notConnected, .noSteps].contains(scans.errors[repo.id]) {
                        ActionButton(title: "scan.openSettings", action: openSettings)
                    }
                }
            }
            .font(.system(size: 13))
            .foregroundStyle(Theme.text)
        }
        .onAppear { scans.loadReport(of: repo) }
    }

    private func status(of work: ScanStore.Work) -> Text {
        switch work {
        case .fetching: Text("scan.fetching")
        case .step(let number, let count, let title): Text("scan.step \("\(number) / \(count): \(title)")")
        }
    }

    static func message(for error: ScanError) -> Text {
        switch error {
        case .notConnected: Text("scan.notConnected")
        case .noSteps: Text("scan.noSteps")
        case .rateLimited: Text("error.rateLimited")
        case .unavailable: Text("scan.unavailable")
        case .tooLarge: Text("scan.tooLarge")
        case .failed(let words): words.isEmpty ? Text("scan.stopped") : Text("scan.failed \(words)")
        }
    }
}
