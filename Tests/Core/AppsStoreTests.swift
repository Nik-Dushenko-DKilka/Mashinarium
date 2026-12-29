import Foundation
import Testing
@testable import Mashinarium

@MainActor
struct AppsStoreTests {
    private final class Opened { var urls: [URL] = []; var trashed: [URL] = []; var fails = false }
    private let opened = Opened()
    private let repo = Samples.repo()

    init() { Sandbox.reset() }

    private func makeStore() -> AppsStore {
        AppsStore { [opened] url in
            if opened.fails { throw CocoaError(.fileNoSuchFile) }
            opened.urls.append(url)
        } trash: { [opened] url in
            if opened.fails { throw CocoaError(.fileWriteNoPermission) }
            opened.trashed.append(url)
            try FileManager.default.removeItem(at: url)
        }
    }

    private func finish(_ store: AppsStore) async { await eventually("the work ends", within: 10) { store.work.isEmpty } }

    private func install(_ store: AppsStore) async {
        store.run(repo)
        await finish(store)
        store.acceptOffer()
        await finish(store)
    }

    @Test func installsOnlyAfterPermissionAndThenStarts() async throws {
        SampleApp.publish(try SampleApp.archive())
        let store = makeStore()
        store.run(repo)
        #expect(store.work[1] == .looking)
        await finish(store)
        #expect(store.offer?.version == "v1.2" && store.offer?.asset.name == "Tool-macOS.zip")
        #expect(!FakeGitHub.allURLs.contains(SampleApp.link), "nothing is downloaded before the answer")

        store.acceptOffer()
        #expect(store.offer == nil && store.work[1] == .downloading(0))
        await finish(store)
        let app = try #require(store.app(of: repo))
        #expect(store.failure == nil && app.exists)
        #expect(app == InstalledApp(repoID: 1, fileName: "Tool.app", version: "v1.2"))
        #expect(app.url.path.hasPrefix(Sandbox.support.path))
        #expect(opened.urls == [app.url])
    }

    @Test func anInstalledAppStartsAtOnceEvenAfterRelaunch() async throws {
        SampleApp.publish(try SampleApp.archive())
        await install(makeStore())
        FakeGitHub.reset()
        let store = makeStore()
        store.run(repo)
        await finish(store)
        #expect(opened.urls.count == 2 && FakeGitHub.allURLs.isEmpty && store.offer == nil)
    }

    @Test func aDeclinedOfferInstallsNothing() async throws {
        SampleApp.publish(try SampleApp.archive())
        let store = makeStore()
        store.run(repo)
        await finish(store)
        store.declineOffer()
        store.acceptOffer()
        #expect(store.offer == nil && store.work.isEmpty && store.installed.isEmpty)
    }

    @Test func aSecondOfferWaitsForTheFirstAnswer() async throws {
        SampleApp.publish(try SampleApp.archive())
        let store = makeStore()
        for id in [1, 2, 1] {
            store.run(Samples.repo(id))
            await finish(store)
            #expect(store.offer?.repo.id == 1)
        }
        store.acceptOffer()
        #expect(store.offer?.repo.id == 2 && store.work[2] == nil)
        await finish(store)
        store.declineOffer()
        #expect(store.offer == nil && store.installed.map(\.repoID) == [1])
    }

    @Test func theDownloadCanBeStopped() async throws {
        SampleApp.publish(try SampleApp.archive(), isDownloadHeld: true)
        let store = makeStore()
        store.run(repo)
        await finish(store)
        store.acceptOffer()
        store.run(repo)  // a second press changes nothing
        await eventually("the download starts") { FakeGitHub.allURLs.contains(SampleApp.link) }
        store.stop(repo)
        await finish(store)
        #expect(store.failure == nil && store.installed.isEmpty && opened.urls.isEmpty)
        #expect(Sandbox.files(in: InstalledApp.folder).isEmpty)
    }

    @Test func aProjectWithoutAnAppSaysSo() async {
        let store = makeStore()
        FakeGitHub.answer { _ in .status(404) }
        store.run(repo)
        await finish(store)
        #expect(store.failure?.error == .noApp && store.offer == nil)
        store.dismissFailure()
        #expect(store.failure == nil)

        FakeGitHub.answer(Samples.project)  // a release without files
        store.run(repo)
        await finish(store)
        #expect(store.failure?.error == .noApp)
    }

    @Test func problemsWithGitHubAreTold() async {
        let store = makeStore()
        store.run(repo)
        await finish(store)
        #expect(store.failure?.error == .unavailable)
        FakeGitHub.answer { _ in .status(403) }
        store.run(repo)
        await finish(store)
        #expect(store.failure?.error == .rateLimited)
    }

    @Test func aFailedDownloadInstallsNothing() async throws {
        let release = FakeGitHub.Reply.json(SampleApp.releaseJSON(Data()))
        FakeGitHub.answer { $0.path().hasSuffix("/latest") ? release : .status(500) }
        let store = makeStore()
        await install(store)
        #expect(store.failure?.error == .unavailable && store.installed.isEmpty)
    }

    @Test func aReplacedFileIsRefused() async throws {
        SampleApp.publish(try SampleApp.archive(), digest: SampleApp.digest(Data("other".utf8)))
        let store = makeStore()
        await install(store)
        #expect(store.failure?.error == .damaged && store.installed.isEmpty && opened.urls.isEmpty)
    }

    @Test func anAppThatDoesNotStartStaysInstalled() async throws {
        SampleApp.publish(try SampleApp.archive())
        opened.fails = true
        let store = makeStore()
        await install(store)
        #expect(store.failure?.error == .cannotOpen && store.app(of: repo) != nil)
    }

    @Test func anAppDeletedElsewhereIsOfferedAgain() async throws {
        SampleApp.publish(try SampleApp.archive())
        let store = makeStore()
        await install(store)
        try FileManager.default.removeItem(at: InstalledApp.folder)
        #expect(makeStore().installed.isEmpty)
        store.run(repo)
        await finish(store)
        #expect(store.offer != nil && opened.urls.count == 1)
    }

    @Test func aDeletedAppGoesToTheTrash() async throws {
        SampleApp.publish(try SampleApp.archive())
        let store = makeStore()
        await install(store)
        let app = try #require(store.app(of: repo))
        opened.fails = true
        store.delete(repo)
        #expect(store.failure?.error == .cannotDelete && store.app(of: repo) == app && app.exists)

        opened.fails = false
        store.delete(Samples.repo(2))  // never installed
        store.delete(repo)
        #expect(opened.trashed == [app.url] && store.installed.isEmpty && makeStore().installed.isEmpty)
        #expect(Sandbox.files(in: InstalledApp.folder).isEmpty)
    }
}
