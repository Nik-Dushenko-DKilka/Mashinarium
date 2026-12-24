import Foundation
import Testing
@testable import Mashinarium

struct ReadmeDigestTests {
    private let prose = "This tool turns long recordings into short summaries that are easy to read."

    private func digest(_ markdown: String, known: String? = nil) -> ReadmeDigest {
        ReadmeDigest(markdown: markdown, baseURL: URL(string: "https://raw.githubusercontent.com/a/b/HEAD/")!, knownDescription: known)
    }

    @Test func readsAWholeReadme() {
        let result = digest(Samples.readme)
        #expect(result.summary == "This tool turns long recordings into short summaries that are easy to read and to share.")
        #expect(
            result.highlights == [
                .init(title: "Fast", text: "Finishes an hour of audio in one minute"),
                .init(title: "Private", text: "Nothing ever leaves your computer"),
            ])
        #expect(result.requirements == "You will need Python 3.12 or newer.")
        #expect(result.images.count == 1)
    }

    @Test func anEmptyReadmeGivesNothing() {
        let result = digest("")
        #expect(result.summary == nil && result.highlights.isEmpty && result.requirements == nil && result.images.isEmpty)
    }

    // MARK: Summary

    @Test(arguments: [
        "Too short to help.", "The following list shows what this project can do for you:",
        "Give this project a star if you like what it does for you!", "You can buy me a coffee to keep this project going, thanks.",
        "Our sponsor pays for the servers that this project runs on.", "This repository is not maintained, please look for another one.",
        "[Documentation of the project](https://a.test) and [Download page](https://b.test)",
    ])
    func skipsTextThatExplainsNothing(paragraph: String) {
        #expect(digest("# Name\n\(paragraph)").summary == nil)
        #expect(digest("# Name\n\(paragraph)\n\n\(prose)").summary == prose)
    }

    @Test func keepsProseWithALink() {
        #expect(
            digest("# N\nThis tool uses [Whisper](https://a.test) to turn long recordings into summaries.").summary
                == "This tool uses Whisper to turn long recordings into summaries.")
    }

    @Test func shortTextIsEnoughInDenseScripts() {
        #expect(digest("# N\n这是一个用来整理录音并生成摘要的小工具").summary == "这是一个用来整理录音并生成摘要的小工具")
        #expect(digest("# N\n太短的文字").summary == nil)
    }

    @Test func doesNotRepeatTheDescription() {
        #expect(
            digest("# N\n\(prose)", known: "THIS TOOL turns long recordings, into short summaries that are easy to read!").summary == nil)
    }

    @Test func aShortFirstParagraphBringsTheSecond() {
        let second = "It also works offline and keeps every recording on your own computer."
        #expect(digest("# N\n\(prose)\n\n\(second)").summary == prose + "\n\n" + second)
        let long = String(repeating: "Long sentences describe a project well. ", count: 4).trimmingCharacters(in: .whitespaces)
        #expect(digest("# N\n\(long)\n\n\(second)").summary == long)
    }

    @Test func aLongSummaryIsShortened() throws {
        let text = String(repeating: "This sentence says something about the project. ", count: 20)
        let summary = try #require(digest("# N\n\(text)").summary)
        #expect(summary.count <= 420 && summary.count > 300 && summary.hasSuffix("project."))
    }

    @Test func ignoresTechnicalSectionsButNotTheProjectName() {
        #expect(digest("# N\n## Installation\n\(prose)").summary == nil)
        #expect(digest("# N\n## Встановлення\n\(prose)").summary == nil)
        #expect(digest("# Easy Install Tool\n\(prose)").summary == prose)
        #expect(digest("# N\n## Usage\nRun the program with the path of your recording.\n## Story\n\(prose)").summary == prose)
    }

    @Test func looksOnlyNearTheTop() {
        let headings = (1...4).map { "## Part \($0)" }.joined(separator: "\n")  // five sections with the untitled start
        #expect(digest("\(headings)\n\(prose)").summary == prose)
        #expect(digest("\(headings)\n## Part 5\n\(prose)").summary == nil)
    }

    // MARK: Highlights

    @Test func needsAtLeastTwoItems() {
        #expect(digest("# N\n## Features\n- Works on every computer").highlights.isEmpty)
        #expect(digest("# N\n## Features\n- Works on every computer\n- Costs nothing at all").highlights.count == 2)
    }

    @Test func plainListsFarFromTheTopDoNotCount() {
        let list = "\n- Works on every computer\n- Costs nothing at all"
        #expect(digest("# N\n## A\n## Other\(list)").highlights.isEmpty)
        #expect(digest("# N\(list)").highlights.count == 2, "right under the project name it does")
        #expect(digest("# N\n## A\n## Other\n- **Portable** works on every computer\n- **Free** costs nothing").highlights.count == 2)
        #expect(digest("# N\n## A\n## Можливості\(list)").highlights.count == 2)
    }

    @Test func prefersTheFeatureList() {
        let result = digest(
            "# N\n- Some first remark\n- Some second remark\n## Features\n- Works on every computer\n- Costs nothing at all")
        #expect(result.highlights.map(\.text) == ["Works on every computer", "Costs nothing at all"])
    }

    @Test func skipsLinksTasksAndTinyItems() {
        let result = digest(
            "# N\n## Features\n- [Just a link](https://a.test)\n- [ ] planned feature\n- [x] finished feature\n- tiny\n- Works on every computer\n- Costs nothing at all"
        )
        #expect(result.highlights.map(\.text) == ["Works on every computer", "Costs nothing at all"])
    }

    @Test func showsFiveAtMost() {
        let items = (1...7).map { "- Useful feature number \($0)" }.joined(separator: "\n")
        #expect(digest("# N\n## Features\n\(items)").highlights.map(\.text.last) == ["1", "2", "3", "4", "5"])
    }

    @Test func technicalListsAreNotHighlights() {
        #expect(digest("# N\n## Installation\n- **Download** the archive\n- **Open** the application").highlights.isEmpty)
    }

    @Test(
        arguments: [
            ("**Fast**: very quick indeed", "Fast", "Very quick indeed"),
            ("**Fast:** very quick indeed", "Fast", "Very quick indeed"),
            ("**Fast** — very quick indeed", "Fast", "Very quick indeed"),
            ("**Fast** - very quick indeed", "Fast", "Very quick indeed"),
            ("**Fast and simple**", "Fast and simple", ""),
            ("Very **fast** indeed", nil, "Very fast indeed"),
        ] as [(String, String?, String)])
    func splitsTitleAndText(item: String, title: String?, text: String) {
        let result = digest("# N\n## Features\n- \(item)\n- Costs nothing at all")
        #expect(result.highlights.first == .init(title: title, text: text))
    }

    @Test func longItemsAreShortened() {
        let long = String(repeating: "word ", count: 60)
        let result = digest("# N\n## Features\n- \(long)\n- **Title**: \(long)")
        #expect(result.highlights.count == 2)
        #expect(result.highlights.allSatisfy { $0.text.count <= 171 && $0.text.hasSuffix("…") })
    }

    // MARK: Requirements

    @Test(arguments: [
        "Requires Python 3.12 or newer.", "You'll need Docker for this.", "You need macOS 14.", "You will need Node installed!",
    ])
    func findsRequirements(sentence: String) {
        #expect(digest("# N\n## Installation\nWelcome here. \(sentence) Then run it.").requirements == sentence)
    }

    @Test(arguments: [
        "You need patience.", "It requires nothing on Windows.", "You need the following 3 things:", "Everything you want on Linux.",
    ])
    func ignoresOtherSentences(sentence: String) { #expect(digest("# N\n\(sentence)").requirements == nil) }

    @Test func ignoresEndlessSentences() {
        #expect(digest("# N\nYou need Python \(String(repeating: "and more ", count: 25)).").requirements == nil)
    }

    // MARK: Exact limits

    /// Words of four letters and a space, cut to the exact length.
    private func text(_ length: Int) -> String { String(String(repeating: "word ", count: length / 5 + 1).prefix(length - 1)) + "." }

    @Test func aSummaryNeedsFortyLettersOrFifteenDenseOnes() {
        #expect(digest("# N\n\(text(40))").summary == text(40))
        #expect(digest("# N\n\(text(39))").summary == nil)
        #expect(digest("# N\n" + String(repeating: "字", count: 15)).summary?.count == 15)
        #expect(digest("# N\n" + String(repeating: "字", count: 14)).summary == nil)
    }

    @Test func aSummaryOf140LettersIsLongEnoughAlone() {
        #expect(digest("# N\n\(text(139))\n\n\(prose)").summary == text(139) + "\n\n" + prose)
        #expect(digest("# N\n\(text(140))\n\n\(prose)").summary == text(140))
    }

    @Test func longTextsAreCutAtTheirLimits() {
        #expect(digest("# N\n\(text(420))").summary?.count == 420)
        #expect(digest("# N\n\(text(421))").summary?.hasSuffix("…") == true)
        for title in ["", "**Title**: "] {
            func first(_ length: Int) -> String? {
                digest("# N\n## Features\n- \(title)W\(text(length).dropFirst())\n- Costs nothing at all").highlights.first?.text
            }
            #expect(first(170)?.count == 170)
            #expect(first(171)?.hasSuffix("…") == true)
        }
    }

    @Test func aRequirementMayHave180Letters() {
        func sentence(_ length: Int) -> String { "You need Python " + text(length - 16) }
        #expect(digest("# N\n\(sentence(180))").requirements?.count == 180)
        #expect(digest("# N\n\(sentence(181))").requirements == nil)
    }

    @Test func textMadeMostlyOfLinksIsSkipped() {
        let link = "[\(text(30))](https://a.test)"
        #expect(digest("# N\n\(link) \(text(29))").summary == nil, "30 of 60 letters are links")
        #expect(digest("# N\n\(link) \(text(30))").summary != nil, "30 of 61")
    }

    @Test func anItemNeedsEightLetters() {
        #expect(
            digest("# N\n## Features\n- 12345678\n- 1234567\n- Costs nothing at all").highlights.map(\.text) == [
                "12345678", "Costs nothing at all",
            ])
    }

    @Test func halfOfTheItemsMakeABoldList() {
        func count(_ items: [String]) -> Int {
            digest("# N\n## A\n## Other\n" + items.map { "- \($0)" }.joined(separator: "\n")).highlights.count
        }
        #expect(count(["**Portable** and small", "Costs nothing at all"]) == 2)
        #expect(count(["**Portable** and small", "Costs nothing at all", "Works on any computer"]) == 0)
    }

    @Test func amongEqualListsTheFirstWins() {
        let result = digest(
            "# N\n## A\n## Features\n- The first list one\n- The first list two\n## Goals\n- The other list one\n- The other list two")
        #expect(result.highlights.first?.text == "The first list one")
    }

    @Test func aFeatureListBeatsAnEarlyOne() {
        let result = digest(
            "- An early remark one\n- An early remark two\n# N\n## Features\n- Works on any computer\n- Costs nothing at all")
        #expect(result.highlights.first?.text == "Works on any computer")
    }
}
