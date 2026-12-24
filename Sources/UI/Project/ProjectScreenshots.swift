import SwiftUI

struct ProjectScreenshots: View {
    let urls: [URL]
    @Environment(\.openGallery) private var openGallery
    /// Broken pictures are neither shown nor paged through.
    @State private var broken: Set<URL> = []

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(Array(urls.enumerated()), id: \.element) { index, url in
                ProjectScreenshot(url: url, number: index + 1, onFailure: { broken.insert(url) }) {
                    openGallery(ImageGallery(urls: urls.filter { !broken.contains($0) }, start: url))
                }
            }
        }
    }
}

struct ProjectScreenshot: View {
    let url: URL
    let number: Int
    let onFailure: () -> Void
    let onOpen: () -> Void
    @State private var isHovered = false

    private let shape = RoundedRectangle(cornerRadius: 8)

    var body: some View {
        AsyncImage(url: url) { phase in
            if let image = phase.image {
                Button(action: onOpen) {
                    image.resizable()
                        .scaledToFit()
                        .clipShape(shape)
                        .overlay { shape.strokeBorder(Theme.light.opacity(isHovered ? 0.8 : 0), lineWidth: 1) }
                        .contentShape(shape)
                }
                .buttonStyle(.plain)
                .pointer(.zoomIn)
                .onHover { isHovered = $0 }
                .help(Text("viewer.open \(String(number))"))
                .accessibilityLabel(Text("viewer.open \(String(number))"))
                .frame(maxWidth: .infinity, maxHeight: 340, alignment: .leading)
            } else if phase.error == nil {
                shape.fill(Theme.dark.opacity(0.35)).frame(height: 200).accessibilityHidden(true)
            } else {
                Color.clear.frame(height: 0).onAppear(perform: onFailure)
            }
        }
    }
}
