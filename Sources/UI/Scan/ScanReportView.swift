import SwiftUI

struct ScanReportView: View {
    let report: ScanReport

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label {
                Text(report.verdict.title).fontWeight(.semibold)
            } icon: {
                Image(systemName: report.verdict.icon).foregroundStyle(report.verdict.color)
            }
            .font(.system(size: 15))
            Text(verbatim: report.answer.summary).lineSpacing(4).textSelection(.enabled)
            ForEach(Array(report.findings.enumerated()), id: \.offset) { row($0.element) }
            Text("scan.checked \("\(report.commit.prefix(7)), \(report.date.formatted(date: .abbreviated, time: .shortened))")")
                .foregroundStyle(Theme.light)
            Text("scan.limits").foregroundStyle(Theme.light).lineSpacing(3)
        }
    }

    private func row(_ finding: ScanAnswer.Finding) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Circle().fill(finding.severity.color).frame(width: 7, height: 7).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: finding.title).fontWeight(.medium)
                Text(verbatim: finding.explanation).lineSpacing(3).foregroundStyle(Theme.text.opacity(0.85))
                Text(verbatim: finding.file + (finding.line.map { ":\($0)" } ?? ""))
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(Theme.light)
            }
            .textSelection(.enabled)
        }
    }
}

extension ScanReport.Verdict {
    var title: LocalizedStringKey {
        switch self {
        case .nothingFound: "scan.nothingFound"
        case .risky: "scan.risky"
        case .dangerous: "scan.dangerous"
        }
    }

    var icon: String { self == .nothingFound ? "checkmark.shield" : "exclamationmark.shield" }

    var color: Color {
        switch self {
        case .nothingFound: Theme.green
        case .risky: Theme.amber
        case .dangerous: Theme.red
        }
    }
}

private extension ScanAnswer.Finding.Severity {
    var color: Color {
        switch self {
        case .low: Theme.light
        case .medium: Theme.amber
        case .high: Theme.red
        }
    }
}

private struct OpenSettingsKey: EnvironmentKey {
    static let defaultValue: () -> Void = {}
}

extension EnvironmentValues {
    /// Leads to the settings from anywhere in the app.
    var openSettings: () -> Void {
        get { self[OpenSettingsKey.self] }
        set { self[OpenSettingsKey.self] = newValue }
    }
}
