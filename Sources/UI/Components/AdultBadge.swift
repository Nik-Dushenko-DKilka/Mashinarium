import SwiftUI

struct AdultBadge: View {
    var body: some View {
        Text(verbatim: "18+")
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(Theme.red)
            .padding(.horizontal, 5)
            .padding(.vertical, 1)
            .background(Theme.red.opacity(0.16), in: RoundedRectangle(cornerRadius: 4))
            .fixedSize()
            .help(Text("project.adult"))
            .accessibilityLabel(Text("project.adult"))
    }
}
