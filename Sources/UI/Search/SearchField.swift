import SwiftUI

struct SearchField: View {
    @Binding var text: String
    let isLoading: Bool
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 8) {
            TextField("search.placeholder", text: $text, prompt: Text("search.placeholder").foregroundStyle(Theme.light))
                .textFieldStyle(.plain)
                .foregroundStyle(Theme.text)
                .focused($isFocused)
            if isLoading { ProgressView().controlSize(.small) }
            if !text.isEmpty {
                IconButton(icon: "xmark.circle.fill", title: "search.clear") {
                    text = ""
                    isFocused = true
                }
            }
        }
        .modifier(SearchFieldFrame(isFocused: isFocused))
        .onAppear { isFocused = true }
    }
}

/// Looks like the search field, but leads to the search section, where the real one waits.
struct SearchFieldButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("search.placeholder")
                .foregroundStyle(Theme.light)
                .frame(maxWidth: .infinity, alignment: .leading)
                .modifier(SearchFieldFrame(isFocused: false))
        }
        .buttonStyle(.plain)
    }
}

/// Both fields share one place and shape, so switching sections looks like a click into the field.
private struct SearchFieldFrame: ViewModifier {
    let isFocused: Bool
    private let shape = RoundedRectangle(cornerRadius: 10)

    func body(content: Content) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Theme.light)
                .accessibilityHidden(true)
            content
        }
        .font(.system(size: 14))
        .padding(.leading, 12)
        .padding(.trailing, 6)
        .frame(height: 38)
        .background(Theme.dark.opacity(0.35), in: shape)
        .overlay { shape.strokeBorder(isFocused ? Theme.light.opacity(0.6) : Theme.medium.opacity(0.4), lineWidth: 1) }
        .contentShape(shape)
        .padding(.horizontal, 24)
        .padding(.bottom, 20)
    }
}
