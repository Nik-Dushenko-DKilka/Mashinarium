import SwiftUI

/// The project's tags; each one leads to other projects with the same tag.
struct ProjectTopics: View {
    let topics: [String]
    let onSearch: (String) -> Void

    var body: some View {
        FlowLayout(spacing: 10, rowSpacing: 4) {
            ForEach(topics, id: \.self) { topic in
                TopicButton(text: "#" + topic, action: onSearch)
            }
        }
    }
}

private struct TopicButton: View {
    let text: String
    let action: (String) -> Void
    @State private var isHovered = false

    var body: some View {
        Button {
            action(text)
        } label: {
            Text(verbatim: text)
                .underline(isHovered)
                .font(.system(size: 12))
                .foregroundStyle(isHovered ? Theme.text : Theme.light)
                .lineLimit(1)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .help(Text("search.sameTopic"))
    }
}
