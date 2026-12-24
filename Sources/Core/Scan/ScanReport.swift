import Foundation

/// What Claude Code answers after each step.
struct ScanAnswer: Codable, Equatable {
    struct Finding: Codable, Equatable {
        enum Severity: String, Codable { case low, medium, high }

        let severity: Severity
        let file: String
        let line: Int?
        let title: String
        let explanation: String
    }

    let summary: String
    let findings: [Finding]

    static let schema = """
        {"type":"object","additionalProperties":false,"required":["summary","findings"],"properties":{\
        "summary":{"type":"string"},"findings":{"type":"array","items":{"type":"object","additionalProperties":false,\
        "required":["severity","file","title","explanation"],"properties":{"severity":{"type":"string","enum":["low","medium","high"]},\
        "file":{"type":"string"},"line":{"type":"integer"},"title":{"type":"string"},"explanation":{"type":"string"}}}}}}
        """
}

/// The result of a whole check. It belongs to one commit: later code may be different.
struct ScanReport: Codable, Equatable {
    enum Verdict { case nothingFound, risky, dangerous }

    let commit: String
    let date: Date
    let answer: ScanAnswer
    /// Which steps and model gave this answer; missing in the first reports.
    var settings: String?

    var verdict: Verdict {
        let severities = answer.findings.map(\.severity)
        return severities.contains(.high) ? .dangerous : severities.contains(.medium) ? .risky : .nothingFound
    }

    /// The worst come first.
    var findings: [ScanAnswer.Finding] {
        [.high, .medium, .low].flatMap { severity in answer.findings.filter { $0.severity == severity } }
    }
}

enum ScanError: Error, Equatable {
    case notConnected, noSteps, rateLimited, unavailable, tooLarge
    /// Claude Code stopped; its own words say why, for example that a limit is used up.
    case failed(String)

    init(_ error: Error) {
        self =
            switch error {
            case let error as ScanError: error
            case GitHubError.rateLimited: .rateLimited
            default: .unavailable
            }
    }
}
