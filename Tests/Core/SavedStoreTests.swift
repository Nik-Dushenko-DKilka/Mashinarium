import Foundation
import Testing
@testable import Mashinarium

@MainActor
struct SavedStoreTests {
    init() { Sandbox.reset() }

    @Test func startsEmpty() {
        let store = SavedStore()
        #expect(store.repos.isEmpty)
        #expect(!store.contains(Samples.repo()))
    }

    @Test func newestComesFirst() {
        let store = SavedStore()
        store.toggle(Samples.repo(1))
        store.toggle(Samples.repo(2))
        #expect(store.repos.map(\.id) == [2, 1])
        #expect(store.contains(Samples.repo(1)))
    }

    @Test func secondToggleRemovesOnlyThatProject() {
        let store = SavedStore()
        (1...3).forEach { store.toggle(Samples.repo($0)) }
        store.toggle(Samples.repo(2))
        #expect(store.repos.map(\.id) == [3, 1])
        #expect(!store.contains(Samples.repo(2)))
    }

    @Test func aRenamedProjectIsStillTheSame() {
        let store = SavedStore()
        store.toggle(Samples.repo(1, name: "before"))
        #expect(store.contains(Samples.repo(1, name: "after")))
    }

    @Test func survivesRelaunch() {
        SavedStore().toggle(Samples.repo(7))
        #expect(SavedStore().repos.map(\.id) == [7])
    }

    @Test func keepsAnUnreadableListAside() throws {
        try FileManager.default.createDirectory(at: Sandbox.support, withIntermediateDirectories: true)
        try Data("precious".utf8).write(to: Sandbox.savedFile)
        let store = SavedStore()
        #expect(store.repos.isEmpty)
        store.toggle(Samples.repo(1))

        let backups = Sandbox.files(in: Sandbox.support).filter { $0 != "saved.json" }
        let backup = try #require(backups.first)
        #expect(backups.count == 1 && backup.hasPrefix("saved-"))
        #expect(try String(contentsOf: Sandbox.support.appending(path: backup), encoding: .utf8) == "precious")
        #expect(SavedStore().repos.map(\.id) == [1])
    }

    @Test func aFailedWriteDoesNotPretendToBeSaved() throws {
        let store = SavedStore()
        try FileManager.default.createDirectory(at: Sandbox.support.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data().write(to: Sandbox.support)  // a file where the folder should be
        store.toggle(Samples.repo(1))
        #expect(store.repos.isEmpty)
    }
}
