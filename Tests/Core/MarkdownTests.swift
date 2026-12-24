import Foundation
import Testing
@testable import Mashinarium

struct MarkdownTests {
    // MARK: Inline text

    @Test(arguments: [
        ("plain text", "plain text"),
        ("**bold**, __strong__, `code`, ~~old~~", "bold, strong, code, old"),
        ("*one* and _two_ (*three*)", "one and two (three)"),
        ("snake_case_name and 2 * 3 * 4", "snake_case_name and 2 * 3 * 4"),
        ("see [the docs](https://a.test) now", "see the docs now"),
        ("see [the docs][ref] now", "see the docs now"),
        ("![logo](a.png) Name", "Name"),
        ("[![badge](a.svg)](https://a.test) Name", "Name"),
        ("a &amp; b &lt;c&gt;&nbsp;d", "a & b <c> d"),
        ("  many \t spaces\nhere  ", "many spaces here"),
        ("", ""),
    ])
    func plainText(markdown: String, expected: String) { #expect(Markdown.plain(markdown) == expected) }

    // MARK: Shortening

    @Test func shortTextStaysWhole() {
        #expect(Markdown.shorten("Exactly ten", to: 11) == "Exactly ten")
        #expect(Markdown.shorten("", to: 5) == "")
    }

    @Test func prefersASentenceEnd() {
        #expect(Markdown.shorten("First sentence here. Second one goes on and on", to: 30) == "First sentence here.")
        #expect(Markdown.shorten("Is it so? Yes it is! And then some more words", to: 30) == "Is it so? Yes it is!")
        #expect(Markdown.shorten("第一句话在这里。第二句话还没有结束呢", to: 12) == "第一句话在这里。")
    }

    @Test func doesNotCutAfterATinySentence() {
        #expect(Markdown.shorten("Hi. This continues with many more words", to: 30) == "Hi. This continues with many…")
    }

    @Test func otherwiseCutsAtAWord() {
        #expect(Markdown.shorten("one two three four", to: 11) == "one two…")
        #expect(Markdown.shorten("one two, three", to: 10) == "one two…", "no comma before the dots")
        #expect(Markdown.shorten("abcdefghijkl", to: 5) == "abcde…")
        #expect(Markdown.shorten("version 1.5 is a number", to: 15) == "version 1.5 is…", "a dot inside a number ends nothing")
    }

    // MARK: Sections

    @Test func splitsByHeadings() {
        let sections = Markdown.sections(in: "intro\n# One\ntext\n## **Two** ##\nmore\n#NotAHeading")
        #expect(sections.map(\.title) == ["", "One", "Two"])
        #expect(sections.map(\.level) == [0, 1, 2])
        #expect(sections.map(\.lines) == [["intro"], ["text"], ["more", "#NotAHeading"]])
    }

    @Test func understandsHTMLHeadings() {
        let sections = Markdown.sections(in: "<h1 align=\"center\">Name</h1>\ntext<br/>more")
        #expect(sections.map(\.title) == ["", "Name"])
        #expect(sections.last?.lines == ["text more"])
    }

    @Test func dropsCodeTablesCommentsAndTags() {
        let text = """
            before
            ```bash
            # not a heading
            ```
            ~~~
            tilde code
            ~~~
            <!-- hidden
            comment -->
            <table><tr><td>cell</td></tr></table>
            <details><summary>More</summary>folded</details>
            | a | b |
            |---|---|
            ---
            ===
            <p>after</p>
            """
        let lines = Markdown.sections(in: text).flatMap(\.lines).map { $0.trimmingCharacters(in: .whitespaces) }
        #expect(lines.filter { !$0.isEmpty } == ["before", "after"])
    }

    @Test func windowsLineEndingsWork() {
        #expect(Markdown.sections(in: "# A\r\ntext\r\n").map(\.title) == ["", "A"])
    }

    @Test func emptyTextHasOneEmptySection() {
        let sections = Markdown.sections(in: "")
        #expect(sections.count == 1 && sections[0].paragraphs.isEmpty && sections[0].listItems.isEmpty)
    }

    // MARK: Paragraphs

    private func section(_ text: String) -> Markdown.Section { .init(lines: text.components(separatedBy: "\n")) }

    @Test func joinsWrappedLines() {
        #expect(section("one\ntwo\n\nthree").paragraphs == ["one two", "three"])
    }

    @Test func skipsQuotesAndLists() {
        #expect(section("> quote\n\ntext").paragraphs == ["text"])
        #expect(section("text\n- item\nwrapped item\n\nafter").paragraphs == ["text", "after"])
        #expect(section("1. item\n\n   part of the item\n\nafter").paragraphs == ["after"])
        #expect(section("2) item\n+ item\n* item").paragraphs == [])
        #expect(section("-5 degrees").paragraphs == ["-5 degrees"], "a dash without a space is no list")
    }

    // MARK: List items

    @Test func readsTopLevelItems() {
        let text = "- one\n  wrapped\n  - nested\n  nested text\n* two\n\nnot an item\n10. three\n+ four"
        #expect(section(text).listItems == ["one wrapped", "two", "three", "four"])
    }

    @Test(arguments: [
        ("- a", true), (" - a", true), ("1. a", true), ("12) a", true), ("  - a", false), ("-a", false), ("- ", false), ("a - b", false),
    ])
    func recognizesListItems(line: String, expected: Bool) { #expect(Markdown.isListItem(line) == expected) }

    @Test func indentedTextBelongsToTheListAboveIt() {
        #expect(section("  indented start\nnext").paragraphs == ["indented start next"], "there is no list yet")
        #expect(section("- item\n\nafter\n  still after").paragraphs == ["after still after"], "the list is over")
        #expect(section("text\n> quote\n\nafter").paragraphs == ["text", "after"])
    }

    @Test func aSentenceMustFillAThirdOfTheLimit() {
        #expect(
            Markdown.shorten("123456789. and some more words here", to: 30) == "123456789. and some more…",
            "10 of 30 is not more than a third")
        #expect(Markdown.shorten("1234567890. and some more words here", to: 30) == "1234567890.")
    }
}
