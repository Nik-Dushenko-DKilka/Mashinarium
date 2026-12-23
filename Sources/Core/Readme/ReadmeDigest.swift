import Foundation

/// The few README parts that help someone decide whether a project suits them.
struct ReadmeDigest: Codable {
    struct Highlight: Codable, Hashable {
        let title: String?
        let text: String
    }

    let summary: String?
    let highlights: [Highlight]
    let requirements: String?
    let images: [URL]

    static let empty = ReadmeDigest(summary: nil, highlights: [], requirements: nil, images: [])
}

extension ReadmeDigest {
    init(markdown: String, baseURL: URL, knownDescription: String?) {
        let sections = Markdown.sections(in: markdown)
        self.init(
            summary: Self.summary(in: sections, knownDescription: knownDescription),
            highlights: Self.highlights(in: sections),
            requirements: Self.requirements(in: sections),
            images: ReadmeImages.find(in: markdown, baseURL: baseURL))
    }

    private static func isTechnical(_ section: Markdown.Section) -> Bool {
        // The top heading is the project name, whatever words it has.
        section.level > 1
            && section.title.contains(
                #/(?i)install|setup|usage|start|try it|build|licen[cs]e|contribut|credit|acknowledg|support|sponsor|docs|documentation|files|scripts|tips|faq|changelog|table of contents|安装|构建|致谢|许可|免责|установка|встановлення/#
            )
    }

    // MARK: Summary

    private static func summary(in sections: [Markdown.Section], knownDescription: String?) -> String? {
        let known = normalized(knownDescription ?? "")
        for section in sections.filter({ !isTechnical($0) }).prefix(5) {
            let texts = section.paragraphs.filter(isProse).map(Markdown.plain).filter { text in
                known.isEmpty || !known.contains(normalized(text))
            }
            guard var result = texts.first else { continue }
            if result.count < 140, texts.count > 1 { result += "\n\n" + texts[1] }
            return Markdown.shorten(result, to: 420)
        }
        return nil
    }

    /// Rejects badges, link rows and calls to star or sponsor.
    private static func isProse(_ paragraph: String) -> Bool {
        let text = Markdown.plain(paragraph)
        let isDense = text.contains(#/\p{Han}|\p{Hiragana}|\p{Katakana}|\p{Hangul}/#)
        guard text.count >= (isDense ? 15 : 40), !text.hasSuffix(":"), !text.hasSuffix("：") else { return false }
        if text.contains(#/(?i)give .*star|buy me a coffee|sponsor|not maintained/#) { return false }
        let linked = paragraph.matches(of: #/\[([^\]]*)\]\([^)]*\)/#).reduce(0) { $0 + $1.1.count }
        return linked * 2 < text.count
    }

    private static func normalized(_ text: String) -> String {
        text.lowercased().filter { $0.isLetter || $0.isNumber }
    }

    // MARK: Highlights

    private static func highlights(in sections: [Markdown.Section]) -> [Highlight] {
        var best: (score: Int, items: [String]) = (0, [])
        for (index, section) in sections.enumerated() where !isTechnical(section) {
            let items = section.listItems.filter { isUsefulItem($0) }
            guard items.count >= 2 else { continue }
            var score = 1
            if section.title.contains(#/(?i)feature|highlight|what it does|overview|goals|why|亮点|特性|功能|можливост|возможност|особенност/#) {
                score += 3
            }
            if index <= 1 { score += 2 }
            if items.filter({ $0.hasPrefix("**") }).count * 2 >= items.count { score += 2 }
            if score > best.score { best = (score, items) }
        }
        guard best.score >= 3 else { return [] }
        return best.items.prefix(5).map(highlight)
    }

    private static func isUsefulItem(_ item: String) -> Bool {
        let isLinkOnly = item.wholeMatch(of: #/\s*\[[^\]]*\]\([^)]*\)\s*/#) != nil
        return !isLinkOnly && !item.hasPrefix("[ ]") && !item.hasPrefix("[x]") && Markdown.plain(item).count >= 8
    }

    private static func highlight(_ item: String) -> Highlight {
        guard let match = item.prefixMatch(of: #/\*\*(.+?)\*\*\s*[:：—–-]?\s*/#) else {
            return Highlight(title: nil, text: Markdown.shorten(Markdown.plain(item), to: 170))
        }
        let title = Markdown.plain(String(match.1)).trimmingCharacters(in: CharacterSet(charactersIn: ":：. "))
        let text = Markdown.plain(String(item[match.range.upperBound...]))
        return Highlight(title: title, text: Markdown.shorten(text.prefix(1).uppercased() + text.dropFirst(), to: 170))
    }

    // MARK: Requirements

    private static func requirements(in sections: [Markdown.Section]) -> String? {
        for text in sections.flatMap(\.paragraphs).map(Markdown.plain) {
            for sentence in text.matches(of: #/.+?(?:[.!?](?=\s|$)|$)/#).map({ $0.0.trimmingPrefix(" ") }) where sentence.count <= 180 {
                if sentence.contains(#/(?i)^requires\b|\byou(['’]ll| will)? need\b/#),
                    sentence.contains(#/(?i)\d|python|node|macos|linux|windows|docker|rust/#),
                    !sentence.hasSuffix(":")
                {
                    return String(sentence)
                }
            }
        }
        return nil
    }
}
