import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var scans: ScanStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                Text("sidebar.settings")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Theme.text)
                ProjectSection(title: "settings.connection") { ConnectionStatus() }
                ScanSettingsEditor(settings: scans.settings)
            }
            .font(.system(size: 13))
            .foregroundStyle(Theme.text)
            .frame(maxWidth: 720, alignment: .leading)
            .padding(.horizontal, 24)
            .padding(.bottom, 32)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.top, Theme.titleBarHeight)
    }
}

/// Whether the person's Claude Code is installed and signed in.
struct ConnectionStatus: View {
    @EnvironmentObject private var scans: ScanStore

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: scans.isReady ? "checkmark.circle.fill" : "circle.dashed")
                    .foregroundStyle(scans.isReady ? Theme.green : Theme.light)
                    .accessibilityHidden(true)
                message
            }
            if !scans.isReady {
                HStack(spacing: 14) {
                    ActionButton(title: "settings.checkAgain") { Task { await scans.checkConnection() } }
                    Link("settings.howToInstall", destination: URL(string: "https://code.claude.com/docs/en/setup")!)
                        .tint(Theme.light)
                }
            }
            Text("settings.privacy").foregroundStyle(Theme.light).lineSpacing(3)
        }
        .task { await scans.checkConnection() }
    }

    private var message: Text {
        switch scans.status {
        case nil: Text("settings.checking")
        case .missing: Text("settings.missing")
        case .signedOut: Text("settings.signedOut")
        case .outdated(let version): Text("settings.outdated \(version)")
        case .ready(let version): Text("settings.ready \(version)")
        }
    }
}
