import Foundation
import Testing
@testable import Mashinarium

struct DiskCacheTests {
    private let cache = DiskCache<[String]>(name: "sample")
    init() { Sandbox.reset() }

    @Test func isEmptyAtFirst() { #expect(cache.load() == nil) }

    @Test func returnsWhatWasSaved() throws {
        cache.save(.init(date: Samples.date, value: ["a", "b"]))
        let entry = try #require(cache.load())
        #expect(entry.value == ["a", "b"])
        #expect(entry.date == Samples.date)
        #expect(Sandbox.files(in: Sandbox.caches) == ["sample.json"])
    }

    @Test func replacesTheOlderEntry() {
        cache.save(.init(date: Date(), value: ["old"]))
        cache.save(.init(date: Date(), value: ["new"]))
        #expect(cache.load()?.value == ["new"])
    }

    @Test func namesDoNotMix() {
        cache.save(.init(date: Date(), value: ["a"]))
        #expect(DiskCache<[String]>(name: "other").load() == nil)
    }

    @Test func ignoresDamagedFiles() throws {
        cache.save(.init(date: Date(), value: ["a"]))
        try Data("{ broken".utf8).write(to: Sandbox.caches.appending(path: "sample.json"))
        #expect(cache.load() == nil)
    }

    @Test(arguments: [(50.0, true), (70.0, false)])
    func isFreshUntilItsAgeLimit(age: Double, isFresh: Bool) {
        let entry = DiskCache<Int>.Entry(date: Date().addingTimeInterval(-age), value: 1)
        #expect(entry.isFresh(for: 60) == isFresh)
    }
}
