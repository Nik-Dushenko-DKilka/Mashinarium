import Foundation

/// Just enough Markdown handling to find readable text in a README.
enum Markdown {
    struct Section {
        var title = ""
        var level = 0
        var lines: [String] = []

        /// Runs of plain text, without headings, quotes or anything belonging to a list.
        var paragraphs: [String] {
            var result: [String] = []
            var isOpen = false
            var isInList = false
            var isAfterBlank = true
            for line in lines {
                let text = line.trimmingCharacters(in: .whitespaces)
                defer { isAfterBlank = text.isEmpty }
                if text.isEmpty {
                    isOpen = false
                } else if text.hasPrefix(">") || text.contains(#/^([-*+]|\d+[.)])\s/#) {
                    isOpen = false
                    isInList = true
                } else if isInList, !isAfterBlank || line.first?.isWhitespace == true {
                    continue
                } else {
                    isInList = false
                    if isOpen { result[result.count - 1] += " " + text } else { result.append(text) }
                    isOpen = true
                }
            }
            return result
        }

        /// Top-level list items with their wrapped lines joined.
        var listItems: [String] {
            var items: [String] = []
            var isOpen = false
            for line in lines {
                if Markdown.isListItem(line) {
                    items.append(line.replacing(#/^\s?([-*+]|\d+[.)])\s+/#, with: ""))
                    isOpen = true
                } else if line.trimmingCharacters(in: .whitespaces).isEmpty || line.contains(#/^\s+([-*+]|\d+[.)])\s/#) {
                    isOpen = false
                } else if isOpen {
                    items[items.count - 1] += " " + line.trimmingCharacters(in: .whitespaces)
                }
            }
            return items
        }
    }

    static func isListItem(_ line: String) -> Bool { line.contains(#/^\s?([-*+]|\d+[.)])\s+\S/#) }

    /// Splits by headings after dropping code, tables and HTML.
    static func sections(in markdown: String) -> [Section] {
        let text =
            markdown
            .replacing("\r\n", with: "\n")
            .replacing(#/(?ms)^\s*(```|~~~).*?^\s*(```|~~~)\s*$/#, with: "")
            .replacing(#/(?s)<!--.*?-->/#, with: "")
            .replacing(#/(?is)<(table|picture|details|sub|pre)\b.*?<\/\1>/#, with: "")
            .replacing(#/(?i)<h[1-6][^>]*>/#, with: "\n# ")
            .replacing(#/(?i)<br\s*\/?>/#, with: " ")
            .replacing(#/<\/?[a-zA-Z][^>]*>/#, with: "")
        var sections = [Section()]
        for line in text.components(separatedBy: "\n") {
            if let heading = line.wholeMatch(of: #/\s{0,3}(#{1,6})\s+(.*?)\s*#*\s*/#) {
                sections.append(Section(title: plain(String(heading.2)), level: heading.1.count))
            } else if !line.contains(#/^\s*(\||[-=*_]{3,}\s*$)/#) {
                sections[sections.count - 1].lines.append(line)
            }
        }
        return sections
    }

    /// Inline Markdown to plain text.
    static func plain(_ text: String) -> String {
        text.replacing(#/\[?!\[[^\]]*\]\([^)]*\)(\]\([^)]*\))?/#, with: "")
            .replacing(#/\[([^\]]*)\]\([^)]*\)/#) { String($0.1) }
            .replacing(#/\[([^\]]*)\]\[[^\]]*\]/#) { String($0.1) }
            .replacing(#/\*\*|__|`|~~/#, with: "")
            .replacing(#/(^|[\s(])[*_]([^*_\s](?:[^*_]*[^*_\s])?)[*_]/#) { String($0.1) + String($0.2) }
            .replacing("&nbsp;", with: " ").replacing("&amp;", with: "&")
            .replacing("&lt;", with: "<").replacing("&gt;", with: ">")
            .replacing(#/\s+/#, with: " ")
            .trimmingCharacters(in: .whitespaces)
    }

    /// Cuts at a sentence end where possible, otherwise at a word.
    static func shorten(_ text: String, to limit: Int) -> String {
        guard text.count > limit else { return text }
        let head = text.prefix(limit)
        if let end = head.matches(of: #/[.!?](?=\s)|[。！？]/#).last?.range.upperBound,
            head.distance(from: head.startIndex, to: end) > limit / 3
        {
            return String(head[..<end])
        }
        let cut = head.lastIndex(of: " ") ?? head.endIndex
        return head[..<cut].trimmingCharacters(in: .whitespaces.union(.punctuationCharacters)) + "…"
    }
}
