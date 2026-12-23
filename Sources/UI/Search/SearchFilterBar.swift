import SwiftUI

struct SearchFilterBar: View {
    @Binding var filters: SearchFilters
    @Binding var order: SearchOrder

    var body: some View {
        FlowLayout {
            FilterMenu(
                title: "search.language", anyTitle: "search.anyLanguage", options: SearchFilters.languages,
                name: { Text(verbatim: $0) }, selection: $filters.language)
            FilterMenu(
                title: "search.stars", anyTitle: "search.anyStars", options: SearchFilters.starSteps,
                name: { Text("search.minStars \($0.formatted())") }, selection: $filters.minStars)
            FilterMenu(
                title: "search.created", anyTitle: "search.anyTime", options: SearchFilters.Period.allCases,
                name: { Text($0.title) }, selection: $filters.period)
            if !filters.isEmpty {
                IconButton(icon: "xmark", title: "search.clearFilters") { filters = SearchFilters() }
            }
            FilterMenu(
                title: "search.sort", anyTitle: "search.bestMatch", options: SearchOrder.Field.allCases,
                name: { Text($0.title) }, selection: $order.field)
            if order.field != nil {
                IconButton(
                    icon: order.isAscending ? "arrow.up" : "arrow.down",
                    title: order.isAscending ? "search.ascending" : "search.descending"
                ) { order.isAscending.toggle() }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A small menu that shows its filter's name, or the choice once there is one.
private struct FilterMenu<Option: Hashable>: View {
    let title: LocalizedStringKey
    let anyTitle: LocalizedStringKey
    let options: [Option]
    let name: (Option) -> Text
    @Binding var selection: Option?
    @State private var isHovered = false

    var body: some View {
        Menu {
            Picker(title, selection: $selection) {
                Text(anyTitle).tag(Option?.none)
                Divider()
                ForEach(options, id: \.self) { name($0).tag(Option?.some($0)) }
            }
            .labelsHidden()
            .pickerStyle(.inline)
        } label: {
            HStack(spacing: 5) {
                selection.map(name) ?? Text(title)
                Image(systemName: "chevron.down").font(.system(size: 8, weight: .semibold))
            }
            .font(.system(size: 12))
            .foregroundStyle(selection != nil || isHovered ? Theme.text : Theme.light)
            .padding(.horizontal, 10)
            .frame(height: 28)  // as high as the buttons beside it
            .background(Theme.rowFill(selected: selection != nil, hovered: true), in: Capsule())
            .contentShape(Capsule())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .onHover { isHovered = $0 }
    }
}

private extension SearchOrder.Field {
    var title: LocalizedStringKey {
        switch self {
        case .stars: "search.byStars"
        case .forks: "search.byForks"
        case .updated: "search.byUpdate"
        }
    }
}

private extension SearchFilters.Period {
    var title: LocalizedStringKey {
        switch self {
        case .week: "search.pastWeek"
        case .month: "search.pastMonth"
        case .year: "search.pastYear"
        }
    }
}
