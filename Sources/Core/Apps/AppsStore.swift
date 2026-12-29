import AppKit

/// Installs, starts and deletes the apps of projects.
@MainActor
final class AppsStore: ObservableObject {
    enum Work: Equatable {
        case looking, unpacking
        case downloading(Double)
    }

    /// An app that waits for the person's permission to be installed.
    struct Offer {
        let repo: Repo
        let version: String
        let asset: Release.Asset
    }

    struct Failure {
        let repo: Repo
        let error: AppError
    }

    @Published private(set) var installed: [InstalledApp] = []
    /// What is happening now, by project.
    @Published private(set) var work: [Int: Work] = [:]
    /// They are answered one after another, so a new one never takes the place of the one being read.
    @Published private var offers: [Offer] = []
    @Published private(set) var failure: Failure?

    private let url = URL.applicationSupportDirectory.appending(path: "Mashinarium/apps.json")
    private let client = GitHubClient()
    private let installer: AppInstaller
    private let open: (URL) async throws -> Void
    private let trash: (URL) throws -> Void
    private var tasks: [Int: Task<Void, Never>] = [:]

    init(
        installer: AppInstaller = AppInstaller(),
        open: @escaping (URL) async throws -> Void = AppsStore.openApp,
        trash: @escaping (URL) throws -> Void = { try FileManager.default.trashItem(at: $0, resultingItemURL: nil) }
    ) {
        self.installer = installer
        self.open = open
        self.trash = trash
        let known = (try? Data(contentsOf: url)).flatMap { try? JSONDecoder().decode([InstalledApp].self, from: $0) }
        installed = (known ?? []).filter(\.exists)
    }

    var offer: Offer? { offers.first }

    func app(of repo: Repo) -> InstalledApp? { installed.first { $0.repoID == repo.id } }

    /// Starts the app; when it is not installed yet, finds it and asks for permission first.
    func run(_ repo: Repo) {
        guard !offers.contains(where: { $0.repo.id == repo.id }) else { return }
        if let app = app(of: repo), app.exists {
            perform(repo, .looking) { [self] in try await launch(app) }
        } else {
            perform(repo, .looking) { [self] in
                guard let release = try await client.latestRelease(of: repo), let asset = release.macApp() else {
                    throw AppError.noApp
                }
                try Task.checkCancellation()
                offers.append(Offer(repo: repo, version: release.tagName, asset: asset))
            }
        }
    }

    func acceptOffer() {
        guard let offer else { return }
        declineOffer()
        let id = offer.repo.id
        perform(offer.repo, .downloading(0)) { [self] in
            let app = try await installer.install(offer.asset, version: offer.version, repoID: id) { step in
                Task { @MainActor in self.show(step, for: id) }
            }
            try remember(installed.filter { $0.repoID != id } + [app])
            try await launch(app)
        }
    }

    func declineOffer() { if !offers.isEmpty { offers.removeFirst() } }
    func dismissFailure() { failure = nil }
    func stop(_ repo: Repo) { tasks[repo.id]?.cancel() }

    /// Moves the app to the Trash, from where it can still be brought back.
    func delete(_ repo: Repo) {
        guard let app = app(of: repo), work[repo.id] == nil else { return }
        do {
            if app.exists { try trash(app.url) }
            try? FileManager.default.removeItem(at: InstalledApp.folder(for: repo.id))
            try remember(installed.filter { $0.repoID != repo.id })
        } catch {
            failure = Failure(repo: repo, error: .cannotDelete)
        }
    }

    // MARK: - Steps

    /// Does one thing at a time for each project and shows what went wrong.
    private func perform(_ repo: Repo, _ start: Work, _ body: @escaping () async throws -> Void) {
        guard work[repo.id] == nil else { return }
        work[repo.id] = start
        tasks[repo.id] = Task {
            do {
                try await body()
            } catch {
                if !Task.isCancelled { failure = Failure(repo: repo, error: AppError(error)) }
            }
            work[repo.id] = nil
            tasks[repo.id] = nil
        }
    }

    private func show(_ step: AppInstaller.Step, for id: Int) {
        guard let current = work[id], current != .unpacking else { return }  // a late report changes nothing
        switch step {
        case .downloading(let part):
            // Whole percents are enough and spare the interface thousands of updates.
            let part = (part * 100).rounded(.down) / 100
            if case .downloading(let shown) = current, part > shown { work[id] = .downloading(part) }
        case .unpacking: work[id] = .unpacking
        }
    }

    private func launch(_ app: InstalledApp) async throws {
        do { try await open(app.url) } catch { throw AppError.cannotOpen }
    }

    private func remember(_ apps: [InstalledApp]) throws {
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(apps).write(to: url, options: .atomic)
        } catch {
            throw AppError.cannotStore
        }
        installed = apps
    }

    nonisolated static func openApp(_ url: URL) async throws {
        _ = try await NSWorkspace.shared.openApplication(at: url, configuration: .init())
    }
}
