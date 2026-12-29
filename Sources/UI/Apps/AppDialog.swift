import SwiftUI

/// Asks for permission to install an app, or tells why something did not work.
struct AppDialog: View {
    @ObservedObject var apps: AppsStore
    @ObservedObject var scans: ScanStore
    let onCheck: (Repo) -> Void
    /// Installing waits until it is known whether the last check is still valid.
    @State private var isReportKnown = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.6)
                .contentShape(Rectangle())
                .onTapGesture(perform: close)
            VStack(alignment: .leading, spacing: 14) {
                if let failure = apps.failure {
                    title("app.failed \(failure.repo.name)")
                    Self.message(for: failure.error)
                    HStack {
                        Spacer()
                        ActionButton(title: "app.understood", action: close).keyboardShortcut(.cancelAction)
                    }
                } else if let offer = apps.offer {
                    title("app.ask \(offer.repo.name)")
                    Text(verbatim: "\(offer.repo.fullName), \(offer.version), \(offer.asset.size.formatted(.byteCount(style: .file)))")
                        .foregroundStyle(Theme.light)
                    let report = scans.currentReport(of: offer.repo)
                    if let verdict = report?.verdict {
                        Label(verdict.title, systemImage: verdict.icon).fontWeight(.semibold).foregroundStyle(verdict.color)
                        Text("app.warning")
                    } else {
                        Label(
                            scans.reports[offer.repo.id] == nil ? "app.unchecked" : "scan.outdated", systemImage: "exclamationmark.shield"
                        )
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.amber)
                        Text("app.responsibility")
                    }
                    HStack(spacing: 10) {
                        Spacer()
                        ActionButton(title: "app.cancel", action: close).keyboardShortcut(.cancelAction)
                        if report == nil {
                            ActionButton(title: "scan.start", isMain: true) {
                                apps.declineOffer()
                                onCheck(offer.repo)
                            }
                        }
                        ActionButton(title: "app.confirm", isMain: report?.verdict == .nothingFound, action: apps.acceptOffer)
                            .disabled(!isReportKnown)
                            .opacity(isReportKnown ? 1 : 0.5)
                    }
                    .task {
                        await scans.refreshReport(of: offer.repo)
                        isReportKnown = true
                    }
                }
            }
            .font(.system(size: 13))
            .lineSpacing(3)
            .foregroundStyle(Theme.text)
            .padding(22)
            .frame(width: 490)
            .background(Theme.background, in: RoundedRectangle(cornerRadius: 14))
            .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.dark, lineWidth: 1) }
        }
    }

    private func close() {
        if apps.failure != nil { apps.dismissFailure() } else { apps.declineOffer() }
    }

    private func title(_ key: LocalizedStringKey) -> some View {
        Text(key).font(.system(size: 16, weight: .semibold)).accessibilityAddTraits(.isHeader)
    }

    static func message(for error: AppError) -> Text {
        switch error {
        case .noApp: Text("app.none")
        case .rateLimited: Text("error.rateLimited")
        case .unavailable: Text("app.unavailable")
        case .damaged: Text("app.damaged")
        case .needsNewerSystem(let version): Text("app.needsSystem \(version)")
        case .cannotStore: Text("app.cannotStore")
        case .cannotOpen: Text("app.cannotOpen")
        case .cannotDelete: Text("app.cannotDelete")
        }
    }
}
