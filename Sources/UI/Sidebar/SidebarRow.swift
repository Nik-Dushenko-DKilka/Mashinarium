import SwiftUI

struct SidebarRow: View {
    let item: SidebarItem
    let isSelected: Bool
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: item.icon)
                    .frame(width: 18)
                Text(item.title)
                Spacer(minLength: 0)
            }
            .font(.system(size: 13))
            .foregroundStyle(isSelected || isHovered ? Theme.text : Theme.light)
            .padding(.horizontal, 10)
            .frame(height: 32)
            .background(
                Theme.rowFill(selected: isSelected, hovered: isHovered),
                in: RoundedRectangle(cornerRadius: 7)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
