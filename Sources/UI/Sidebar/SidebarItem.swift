import SwiftUI

enum SidebarItem: CaseIterable, Identifiable {
    case discover, search, saved

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .discover: "sidebar.discover"
        case .search: "sidebar.search"
        case .saved: "sidebar.saved"
        }
    }

    var icon: String {
        switch self {
        case .discover: "square.grid.2x2"
        case .search: "magnifyingglass"
        case .saved: "bookmark"
        }
    }
}
