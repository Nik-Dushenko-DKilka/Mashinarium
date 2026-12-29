import SwiftUI

struct Sidebar: View {
    @Binding var selection: SidebarItem

    var body: some View {
        VStack(spacing: 2) {
            ForEach(SidebarItem.menu) { item in
                SidebarRow(item: item, isSelected: item == selection) { selection = item }
            }
            Spacer(minLength: 0)
            SidebarFooter(isInSettings: selection == .settings) { selection = .settings }
        }
        .padding(.horizontal, 10)
        .padding(.top, Theme.titleBarHeight)
        .padding(.bottom, 10)
    }
}
