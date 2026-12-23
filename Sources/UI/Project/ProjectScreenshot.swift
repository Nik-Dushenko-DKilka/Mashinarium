import SwiftUI

struct ProjectScreenshot: View {
    let url: URL

    var body: some View {
        AsyncImage(url: url) { phase in
            if let image = phase.image {
                image.resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .frame(maxWidth: .infinity, maxHeight: 340, alignment: .leading)
            } else if phase.error == nil {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Theme.dark.opacity(0.35))
                    .frame(height: 200)
            }
        }
        .accessibilityHidden(true)
    }
}
