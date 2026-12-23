import SwiftUI

struct Avatar: View {
    let url: URL
    let size: CGFloat

    var body: some View {
        AsyncImage(url: url.appending(queryItems: [.init(name: "s", value: String(Int(size * 2)))])) {
            $0.resizable()
        } placeholder: {
            Theme.dark
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size / 5))
        .accessibilityHidden(true)
    }
}
