import SwiftUI

/// A button with a word on it; the main one of a group is green.
struct ActionButton: View {
    let title: LocalizedStringKey
    var icon: String?
    var isMain = false
    let action: () -> Void
    @State private var isHovered = false
    private let shape = RoundedRectangle(cornerRadius: 7)

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                if let icon { Image(systemName: icon).font(.system(size: 11, weight: .semibold)) }
                Text(title).font(.system(size: 13, weight: .medium)).fixedSize()
            }
            .foregroundStyle(isMain ? Theme.green : Theme.text)
            .padding(.horizontal, 14)
            .frame(height: 30)
            .background((isMain ? Theme.green : Theme.light).opacity(isHovered ? 0.28 : 0.14), in: shape)
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .pointer(.hand)
        .onHover { isHovered = $0 }
    }
}
