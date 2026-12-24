import SwiftUI

/// Placeholder for the signed-in person, with the settings button.
struct SidebarFooter: View {
    let isInSettings: Bool
    let onSettings: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "person.fill")
                .font(.system(size: 12))
                .foregroundStyle(Theme.light)
                .frame(width: 28, height: 28)
                .background(Theme.dark, in: Circle())
                .accessibilityHidden(true)
            Text("sidebar.userPlaceholder")
                .font(.system(size: 13))
                .foregroundStyle(Theme.light)
                .lineLimit(1)
            Spacer(minLength: 0)
            IconButton(icon: "gearshape", title: "sidebar.settings", isActive: isInSettings, action: onSettings)
        }
        .padding(.leading, 6)
    }
}
