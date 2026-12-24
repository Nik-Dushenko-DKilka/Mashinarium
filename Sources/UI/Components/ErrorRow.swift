import SwiftUI

/// Says why a list did not load and offers another try.
struct ErrorRow: View {
    let error: GitHubError
    let retry: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Text(error == .rateLimited ? "error.rateLimited" : "error.unavailable")
            Button("project.retry", action: retry)
        }
        .font(.system(size: 12))
        .foregroundStyle(Theme.text)
    }
}
