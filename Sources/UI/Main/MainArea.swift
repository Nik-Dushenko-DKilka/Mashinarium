import SwiftUI

struct MainArea: View {
    let selection: SidebarItem
    @StateObject private var popular = PopularStore()
    @Environment(\.openURL) private var openURL

    var body: some View {
        Group {
            switch selection {
            case .discover: DiscoverView(store: popular) { openURL($0.htmlUrl) }
            case .search, .saved: Color.clear // not designed yet
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
