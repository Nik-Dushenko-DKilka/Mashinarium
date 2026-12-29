import SwiftUI

/// Asks for permission to install an app, or tells why something did not work.
struct AppDialog: View {
    @ObservedObject var apps: AppsStore
    @ObservedObject var scans: ScanStore
    let onCheck: (Repo) -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.6)
                .contentShape(Rectangle())
                .onTapGesture(perform: close)
            VStack(alignment: .leading, spacing: 14) {
                if let failure = apps.failure {
                    DialogTitle(text: "app.failed \(failure.repo.name)")
                    Self.message(for: failure.error)
                    HStack {
                        Spacer()
                        ActionButton(title: "app.understood", action: close).keyboardShortcut(.cancelAction)
                    }
                } else if let offer = apps.offer {
                    OfferView(offer: offer, apps: apps, scans: scans, onCheck: onCheck)
                        .id(offer.repo.id)  // the next question starts from the beginning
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

private struct DialogTitle: View {
    let text: LocalizedStringKey

    var body: some View { Text(text).font(.system(size: 16, weight: .semibold)).accessibilityAddTraits(.isHeader) }
}

/// The question before an app is installed, with what is known about the project's safety.
private struct OfferView: View {
    let offer: AppsStore.Offer
    @ObservedObject var apps: AppsStore
    @ObservedObject var scans: ScanStore
    let onCheck: (Repo) -> Void
    /// Installing waits until it is known whether the last check is still valid.
    @State private var isCheckKnown = false

    var body: some View {
        let check = scans.lastCheck(of: offer.repo)
        VStack(alignment: .leading, spacing: 14) {
            DialogTitle(text: "app.ask \(offer.repo.name)")
            Text(verbatim: "\(offer.repo.fullName), \(offer.version), \(offer.asset.size.formatted(.byteCount(style: .file)))")
                .foregroundStyle(Theme.light)
            if isCheckKnown {
                explanation(of: check)
            } else {
                Text("app.comparing").foregroundStyle(Theme.light)
            }
            HStack(spacing: 10) {
                Spacer()
                ActionButton(title: "app.cancel", action: apps.declineOffer).keyboardShortcut(.cancelAction)
                if isCheckKnown, verdict(of: check) == nil {
                    ActionButton(title: "scan.start", isMain: true) {
                        apps.declineOffer()
                        onCheck(offer.repo)
                    }
                }
                ActionButton(title: "app.confirm", isMain: isCheckKnown && verdict(of: check) == .nothingFound, action: apps.acceptOffer)
                    .disabled(!isCheckKnown)
                    .opacity(isCheckKnown ? 1 : 0.5)
            }
        }
        .task {
            await scans.refreshReport(of: offer.repo)
            isCheckKnown = true
        }
    }

    private func verdict(of check: ScanStore.LastCheck) -> ScanReport.Verdict? {
        if case .current(let report) = check { report.verdict } else { nil }
    }

    @ViewBuilder private func explanation(of check: ScanStore.LastCheck) -> some View {
        switch check {
        case .current(let report):
            Label(report.verdict.title, systemImage: report.verdict.icon).fontWeight(.semibold).foregroundStyle(report.verdict.color)
            Text("app.checkedCode \(offer.version)")
            Text("app.warning")
        case .none: caution("app.unchecked")
        case .codeChanged: caution("scan.outdated")
        case .settingsChanged: caution("app.otherSettings")
        case .unknown: caution("app.unconfirmed")
        }
    }

    @ViewBuilder private func caution(_ reason: LocalizedStringKey) -> some View {
        Label(reason, systemImage: "exclamationmark.shield").fontWeight(.semibold).foregroundStyle(Theme.amber)
        Text("app.responsibility")
    }
}
