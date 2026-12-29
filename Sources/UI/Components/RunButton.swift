import SwiftUI

/// Placeholder: will launch the project once launching exists.
struct RunButton: View {
    static let size: CGFloat = 29

    @State private var isHovered = false
    private let shape = RoundedRectangle(cornerRadius: 7)

    var body: some View {
        Button {
        } label: {
            Image(systemName: "play.fill")
                .font(.system(size: 11))
                .foregroundStyle(Theme.green)
                .frame(width: Self.size, height: Self.size)
                .background(isHovered ? Theme.green.opacity(0.2) : Theme.dark.opacity(0.5), in: shape)
                .overlay { shape.strokeBorder(isHovered ? Theme.green.opacity(0.5) : Theme.medium.opacity(0.6), lineWidth: 1) }
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .pointer(.hand)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.2)) { isHovered = hovering }
        }
        .help(Text("project.run"))
        .accessibilityLabel(Text("project.run"))
    }
}
