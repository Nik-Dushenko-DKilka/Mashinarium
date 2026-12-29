import Foundation

/// Checks projects and keeps the reports.
@MainActor
final class ScanStore: ObservableObject {
    enum Work: Equatable {
        case fetching
        /// The number of the step, counted from one, how many there are, and its name.
        case step(Int, of: Int, String)
    }

    @Published private(set) var status: ClaudeCode.Status?
    @Published private(set) var work: [Int: Work] = [:]
    @Published private(set) var reports: [Int: ScanReport] = [:]
    @Published private(set) var errors: [Int: ScanError] = [:]
    /// Projects whose code has changed since their report.
    @Published private(set) var outdated: Set<Int> = []
    /// Projects that were asked to be checked again although nothing has changed.
    @Published private(set) var unchanged: Set<Int> = []

    let settings: ScanSettings
    private let claude: ClaudeCode
    private let client = GitHubClient()
    private var tasks: [Int: Task<Void, Never>] = [:]

    init(claude: ClaudeCode = ClaudeCode(), settings: ScanSettings? = nil) {
        self.claude = claude
        self.settings = settings ?? ScanSettings()
    }

    var isReady: Bool { if case .ready = status { true } else { false } }

    func checkConnection() async { status = await claude.status() }

    func loadReport(of repo: Repo) {
        guard reports[repo.id] == nil, let data = try? Data(contentsOf: Self.file(for: repo)) else { return }
        reports[repo.id] = try? JSONDecoder().decode(ScanReport.self, from: data)
    }

    /// The report, unless the project has changed since then.
    func currentReport(of repo: Repo) -> ScanReport? { outdated.contains(repo.id) ? nil : reports[repo.id] }

    /// Finds out whether the last report still describes the project's newest code.
    func refreshReport(of repo: Repo) async {
        loadReport(of: repo)
        guard reports[repo.id] != nil, let commit = try? await client.latestCommit(of: repo) else { return }
        compare(repo, with: commit)
    }

    private func compare(_ repo: Repo, with commit: String) {
        if reports[repo.id]?.commit == commit { outdated.remove(repo.id) } else { outdated.insert(repo.id) }
    }

    /// Checks the newest code. When neither it nor the settings have changed, the last report is still the answer.
    func scan(_ repo: Repo) {
        guard work[repo.id] == nil else { return }
        errors[repo.id] = nil
        unchanged.remove(repo.id)
        work[repo.id] = .fetching
        tasks[repo.id] = Task {
            do {
                try await perform(repo)
            } catch {
                if !Task.isCancelled { errors[repo.id] = ScanError(error) }
            }
            work[repo.id] = nil
            tasks[repo.id] = nil
        }
    }

    func stop(_ repo: Repo) { tasks[repo.id]?.cancel() }

    private func perform(_ repo: Repo) async throws {
        loadReport(of: repo)
        var newest: String?
        if let report = reports[repo.id] {
            let commit = try await client.latestCommit(of: repo)
            compare(repo, with: commit)
            if report.commit == commit, report.settings ?? settings.fingerprint == settings.fingerprint {
                unchanged.insert(repo.id)
                return
            }
            newest = commit
        }
        if !isReady { await checkConnection() }
        guard isReady else { throw ScanError.notConnected }
        let steps = settings.usableSteps, fingerprint = settings.fingerprint
        guard !steps.isEmpty else { throw ScanError.noSteps }
        let files = FileManager.default
        let workshop = files.temporaryDirectory.appending(path: "mashinarium-scan-\(UUID().uuidString)")
        try files.createDirectory(at: workshop, withIntermediateDirectories: true)
        defer { try? files.removeItem(at: workshop) }

        let commit: String
        if let newest { commit = newest } else { commit = try await client.latestCommit(of: repo) }
        let code = try await SourceCode.fetch(repo, commit: commit, into: workshop)
        let answer = try await CodeScanner(claude: claude).scan(
            code.folder, steps: steps, model: settings.model, language: Self.language, workshop: workshop
        ) { index in
            work[repo.id] = .step(index + 1, of: steps.count, steps[index].title)
        }
        let report = ScanReport(commit: code.commit, date: Date(), answer: answer, settings: fingerprint)
        reports[repo.id] = report
        outdated.remove(repo.id)
        try? files.createDirectory(at: Self.file(for: repo).deletingLastPathComponent(), withIntermediateDirectories: true)
        try? JSONEncoder().encode(report).write(to: Self.file(for: repo), options: .atomic)
    }

    /// The language the interface is shown in.
    private static var language: String {
        let code = Bundle.main.preferredLocalizations.first ?? "en"
        return Locale(identifier: "en").localizedString(forLanguageCode: code) ?? "English"
    }

    private static func file(for repo: Repo) -> URL {
        URL.applicationSupportDirectory.appending(path: "Mashinarium/Reports/\(repo.id).json")
    }
}
