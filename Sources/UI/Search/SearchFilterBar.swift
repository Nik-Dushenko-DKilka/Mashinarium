import SwiftUI

struct SearchFilterBar: View {
    @Binding var filters: SearchFilters

    var body: some View {
        HStack(spacing: 8) {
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
            Spacer(minLength: 0)
        }
        .frame(height: 28)  // the same with and without the button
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
            .frame(height: 26)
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

private extension SearchFilters.Period {
    var title: LocalizedStringKey {
        switch self {
        case .week: "search.pastWeek"
        case .month: "search.pastMonth"
        case .year: "search.pastYear"
        }
    }
}
