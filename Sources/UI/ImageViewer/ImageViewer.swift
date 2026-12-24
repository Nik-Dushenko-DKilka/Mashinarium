import SwiftUI

/// Shows one picture as large as the window allows; arrows lead to the others.
struct ImageViewer: View {
    @State var gallery: ImageGallery
    let onClose: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.92)
                .contentShape(Rectangle())
                .onTapGesture(perform: onClose)
            FullImage(url: gallery.current)
                .id(gallery.current)
                .padding(.horizontal, gallery.urls.count > 1 ? 72 : 24)
                .padding(.vertical, 56)
            HStack {
                if gallery.hasPrevious {
                    ViewerButton(icon: "chevron.left", title: "viewer.previous") { gallery.move(by: -1) }
                        .keyboardShortcut(.leftArrow, modifiers: [])
                }
                Spacer()
                if gallery.hasNext {
                    ViewerButton(icon: "chevron.right", title: "viewer.next") { gallery.move(by: 1) }
                        .keyboardShortcut(.rightArrow, modifiers: [])
                }
            }
            .padding(.horizontal, 16)
            VStack {
                ZStack {
                    if gallery.urls.count > 1 {
                        Text(verbatim: "\(gallery.index + 1) / \(gallery.urls.count)")
                            .font(.system(size: 13).monospacedDigit())
                            .foregroundStyle(Theme.text)
                    }
                    HStack {
                        Spacer()
                        ViewerButton(icon: "xmark", title: "viewer.close", isPlain: true, action: onClose)
                            .keyboardShortcut(.cancelAction)
                    }
                }
                Spacer()
            }
            .padding([.horizontal, .top], 16)  // the cross sits evenly in the corner
        }
    }
}

private struct FullImage: View {
    /// Small pictures grow at most this much, so they do not turn into a blur.
    private static let maxEnlargement: CGFloat = 2

    let url: URL
    @State private var image: NSImage?
    @State private var hasFailed = false

    var body: some View {
        Group {
            if let image {
                Image(nsImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(
                        maxWidth: image.size.width * Self.maxEnlargement, maxHeight: image.size.height * Self.maxEnlargement
                    )
                    .accessibilityHidden(true)
            } else if hasFailed {
                Text("viewer.failed").font(.system(size: 14)).foregroundStyle(Theme.light)
            } else {
                ProgressView().controlSize(.small)
            }
        }
        .task {
            let data = try? await URLSession.shared.data(from: url).0
            image = data.flatMap(NSImage.init(data:))
            hasFailed = image == nil && !Task.isCancelled
        }
    }
}

private struct ViewerButton: View {
    let icon: String
    let title: LocalizedStringKey
    /// Only the symbol, without the circle behind it.
    var isPlain = false
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(isPlain && !isHovered ? Theme.light : Theme.text)
                .frame(width: 40, height: 40)
                .background(isPlain ? .clear : isHovered ? Theme.medium : Theme.dark, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .help(Text(title))
        .accessibilityLabel(Text(title))
    }
}
