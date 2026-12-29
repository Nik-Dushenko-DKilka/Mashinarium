import SwiftUI

enum SidebarItem: Identifiable {
    case discover, search, saved, settings

    /// The settings have their own button below the menu.
    static let menu: [SidebarItem] = [.discover, .search, .saved]

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .discover: "sidebar.discover"
        case .search: "sidebar.search"
        case .saved: "sidebar.saved"
        case .settings: "sidebar.settings"
        }
    }

    var icon: String {
        switch self {
        case .discover: "square.grid.2x2"
        case .search: "magnifyingglass"
        case .saved: "bookmark"
        case .settings: "gearshape"
        }
    }
}
