import SwiftUI

struct RecentSearchList: View {
    let items: [String]
    let onChoose: (String) -> Void
    let onClear: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text("search.recent").font(.system(size: 12, weight: .medium)).foregroundStyle(Theme.light)
                Spacer()
                IconButton(icon: "trash", title: "search.clearRecent", action: onClear)
            }
            .padding(.leading, 10)
            ForEach(items, id: \.self) { item in
                RecentSearchRow(text: item) { onChoose(item) }
            }
        }
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}

private struct RecentSearchRow: View {
    let text: String
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: "clock").foregroundStyle(Theme.light).accessibilityHidden(true)
                Text(verbatim: text).foregroundStyle(Theme.text).lineLimit(1)
            }
            .font(.system(size: 13))
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity, minHeight: 32, alignment: .leading)
            .background(Theme.rowFill(selected: false, hovered: isHovered), in: RoundedRectangle(cornerRadius: 7))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}
