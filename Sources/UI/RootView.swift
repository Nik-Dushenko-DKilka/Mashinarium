import SwiftUI

struct RootView: View {
    @State private var selection: SidebarItem = .discover

    var body: some View {
        HStack(spacing: 0) {
            Sidebar(selection: $selection)
                .frame(width: Theme.sidebarWidth)
            Rectangle()
                .fill(Theme.divider)
                .frame(width: 1)
            MainArea(selection: $selection)
        }
        .background(Theme.background)
        .ignoresSafeArea()
    }
}
