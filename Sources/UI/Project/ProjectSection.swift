import SwiftUI

struct ProjectSection<Content: View>: View {
    let title: LocalizedStringKey
    var count: String?
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text(title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Theme.text)
                    .accessibilityAddTraits(.isHeader)
                if let count {
                    Text(count).font(.system(size: 13)).foregroundStyle(Theme.light)
                }
            }
            content
        }
    }
}
