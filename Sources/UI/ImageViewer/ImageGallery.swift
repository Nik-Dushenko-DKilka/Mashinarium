import SwiftUI

/// Pictures to look through and the one on screen.
struct ImageGallery: Equatable {
    let urls: [URL]
    private(set) var index: Int

    init?(urls: [URL], start: URL) {
        guard let index = urls.firstIndex(of: start) else { return nil }
        self.urls = urls
        self.index = index
    }

    var current: URL { urls[index] }
    var hasPrevious: Bool { index > 0 }
    var hasNext: Bool { index < urls.count - 1 }

    mutating func move(by step: Int) { index = min(max(index + step, 0), urls.count - 1) }
}

extension EnvironmentValues {
    /// Opens the viewer over the whole window.
    var openGallery: (ImageGallery?) -> Void {
        get { self[OpenGalleryKey.self] }
        set { self[OpenGalleryKey.self] = newValue }
    }
}

private struct OpenGalleryKey: EnvironmentKey {
    static let defaultValue: (ImageGallery?) -> Void = { _ in }
}
