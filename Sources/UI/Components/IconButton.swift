import SwiftUI

struct IconButton: View {
    let icon: String
    let title: LocalizedStringKey
    var isActive = false
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundStyle(isHovered || isActive ? Theme.text : Theme.light)
                .frame(width: 28, height: 28)
                .background(
                    Theme.rowFill(selected: false, hovered: isHovered),
                    in: RoundedRectangle(cornerRadius: 7)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .help(Text(title))
        .accessibilityLabel(Text(title))
    }
}
