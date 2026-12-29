import SwiftUI
import Testing
@testable import Mashinarium

@MainActor
struct ImageViewerTests {
    init() { Sandbox.reset() }

    /// A project whose README has the given pictures; those named "broken" do not load.
    private func openProject(pictures: [String]) async -> Screen {
        let readme = "# Project\n" + pictures.map { "![](\($0).png)" }.joined(separator: "\n\n")
        FakeGitHub.answer { url in
            if url.path().hasSuffix("/README.md") { return .text(readme) }
            if url.path().hasSuffix(".png") {
                return url.path().contains("broken") ? .status(404) : FakeGitHub.Reply(body: Samples.picture(width: 400, height: 200))
            }
            return Samples.fullPages(url)
        }
        let screen = Screen(RootView())
        await screen.press("project-1,")
        return screen
    }

    @Test func aClickEnlargesAndTheArrowsPageThrough() async {
        let screen = await openProject(pictures: ["a", "b", "c"])
        defer { screen.close() }
        await screen.press("Enlarge image 2")
        await screen.waitFor("2 / 3")
        #expect(!screen.shows("Discover") && !screen.shows("Back to list"), "only the viewer can be used")

        await screen.press("Next image")
        await screen.waitFor("3 / 3")
        #expect(screen.button("Next image") == nil, "the last one")
        await screen.press(.right)
        #expect(screen.shows("3 / 3"))
        await screen.press(.left)
        await screen.press(.left)
        await screen.waitFor("1 / 3")
        #expect(screen.button("Previous image") == nil, "the first one")
    }

    @Test func escapeClosesTheViewerFirstAndThenTheProject() async {
        let screen = await openProject(pictures: ["a", "b"])
        defer { screen.close() }
        await screen.press("Enlarge image 1")
        await screen.waitFor("1 / 2")
        await screen.pressEscape()
        await screen.waitUntilGone("1 / 2")
        await screen.waitFor("Back to list")
        await screen.pressEscape()
        await screen.waitUntilGone("Back to list")
    }

    @Test func aSinglePictureHasNoArrowsAndBrokenOnesAreSkipped() async {
        let screen = await openProject(pictures: ["broken-1", "good", "broken-2"])
        defer { screen.close() }
        await eventually("the broken ones fail") { FakeGitHub.allURLs.filter { $0.contains("broken") }.count == 2 }
        await screen.press("Enlarge image 2")
        await screen.waitFor("Close")
        await settle()
        #expect(!screen.shows(" / ") && screen.button("Next image") == nil && screen.button("Previous image") == nil)
        await screen.press("Close")
        await screen.waitFor("Back to list")
    }

    @Test func aClickBesideThePictureCloses() async throws {
        FakeGitHub.answer { _ in FakeGitHub.Reply(body: Samples.picture(width: 100, height: 50)) }
        var closed = 0
        let url = URL(string: "https://raw.githubusercontent.com/a/b.png")!
        let gallery = try #require(ImageGallery(urls: [url], start: url))
        let screen = Screen(ImageViewer(gallery: gallery) { closed += 1 }, width: 800, height: 600)
        defer { screen.close() }
        // The picture is red and grows to 200 × 100 points at most.
        await eventually("the picture shows") { screen.color(x: 400, y: 300)[0] > 200 }
        #expect(screen.color(x: 310, y: 300)[0] > 200 && screen.color(x: 290, y: 300)[0] < 60)
        #expect(screen.color(x: 400, y: 260)[0] > 200 && screen.color(x: 400, y: 240)[0] < 60)
        // The cross at the top right has no circle behind it.
        #expect(screen.color(x: 764, y: 22).allSatisfy { $0 < 10 })
        let cross = try #require(screen.button("Close")).frame, window = screen.window.frame
        #expect(window.maxX - cross.midX == window.maxY - cross.midY, "as far from the top as from the side")
        try await screen.click(x: 400, y: 300)
        #expect(closed == 0, "the picture itself does nothing")
        try await screen.click(x: 100, y: 300)
        #expect(closed == 1)
    }

    @Test func saysWhenThePictureDoesNotLoad() async throws {
        let url = URL(string: "https://raw.githubusercontent.com/a/b.png")!
        let gallery = try #require(ImageGallery(urls: [url], start: url))
        let screen = Screen(ImageViewer(gallery: gallery) {})
        defer { screen.close() }
        await screen.waitFor("This image couldn't be loaded")
    }

    @Test func theGalleryStaysWithinItsPictures() throws {
        let urls = ["a", "b"].map { URL(string: "https://pictures.test/\($0)")! }
        #expect(ImageGallery(urls: [], start: urls[0]) == nil)
        var gallery = try #require(ImageGallery(urls: urls, start: urls[1]))
        gallery.move(by: 1)
        #expect(gallery.current == urls[1])
        gallery.move(by: -5)
        #expect(gallery.current == urls[0])
    }
}
