import SwiftUI

struct DiscoverHeader: View {
    @ObservedObject var store: PopularStore

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("discover.title")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(Theme.text)
                    HStack(spacing: 12) {
                        Text("discover.subtitle")
                        if let date = store.updatedAt {
                            Text("discover.updated \(date.formatted(.dateTime.day().month().hour().minute()))")
                        }
                    }
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.light)
                }
                Spacer(minLength: 12)
                IconButton(icon: "arrow.clockwise", title: "discover.refresh") {
                    Task { await store.refresh() }
                }
                .disabled(store.isLoading)
                .opacity(store.isLoading ? 0.4 : 1)
            }
            if let error = store.error {
                Label(message(for: error), systemImage: "exclamationmark.triangle")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.text)
            }
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 14)
    }

    private func message(for error: GitHubError) -> LocalizedStringKey {
        switch error {
        case .rateLimited: "error.rateLimited"
        case .notFound, .rejected, .unavailable: "error.unavailable"
        }
    }
}
