import SwiftUI

struct Sidebar: View {
    @Binding var selection: SidebarItem

    var body: some View {
        VStack(spacing: 2) {
            ForEach(SidebarItem.allCases) { item in
                SidebarRow(item: item, isSelected: item == selection) { selection = item }
            }
            Spacer(minLength: 0)
            SidebarFooter()
        }
        .padding(.horizontal, 10)
        .padding(.top, Theme.titleBarHeight)
        .padding(.bottom, 10)
    }
}
