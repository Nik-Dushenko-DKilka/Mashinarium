import Foundation
import Testing
@testable import Mashinarium

struct ReadmeImagesTests {
    private func find(_ markdown: String) -> [String] {
        ReadmeImages.find(in: markdown, baseURL: URL(string: "https://raw.githubusercontent.com/a/b/HEAD/")!).map(\.absoluteString)
    }

    @Test(arguments: [
        ("![x](docs/a.png)", "https://raw.githubusercontent.com/a/b/HEAD/docs/a.png"),
        ("![](./a.JPG)", "https://raw.githubusercontent.com/a/b/HEAD/a.JPG"),
        ("![x](a.gif \"title\")", "https://raw.githubusercontent.com/a/b/HEAD/a.gif"),
        ("<img alt='x' src='a.webp'>", "https://raw.githubusercontent.com/a/b/HEAD/a.webp"),
        ("<IMG SRC=\"a.jpeg\" width=\"800\">", "https://raw.githubusercontent.com/a/b/HEAD/a.jpeg"),
        ("![x](https://user-images.githubusercontent.com/1/a.png)", "https://user-images.githubusercontent.com/1/a.png"),
        ("![x](https://github.com/user-attachments/assets/12-34)", "https://github.com/user-attachments/assets/12-34"),
    ])
    func accepted(markdown: String, expected: String) { #expect(find(markdown) == [expected]) }

    @Test(arguments: [
        "", "[a link](docs/a.png)", "![x](https://img.shields.io/a.png)", "![x](http://raw.githubusercontent.com/a.png)",
        "![x](https://github.com/a/b/blob/main/a.png)", "![x](a.svg)", "![x](demo.mp4)", "![x](docs/Logo.png)", "![x](app-icon.png)",
        "![x](badge.png)", "![x](avatar.jpg)", "![x](https://github.com/a/assets/movie.mp4)", "![x](data:image/png;base64,AAAA)",
        "<img src='a.png' width='120'>", "<img width=299 src='a.png'>",
    ])
    func rejected(markdown: String) { #expect(find(markdown) == []) }

    @Test(arguments: ["<img src='a.png' width='300'>", "<img src='a.png' width='80%'>", "<img src='a.png' width='100%'>"])
    func wideOnesStay(markdown: String) { #expect(find(markdown).count == 1) }

    @Test func keepsTheOrderWithoutRepeats() {
        let found = find("<img src='1.png'>\n![x](2.png)\n![x](1.png)\n<img src='3.png'>\n![x](4.png)")
        #expect(found.map { $0.suffix(5) } == ["1.png", "2.png", "3.png"].map { $0[...] })
    }
}
