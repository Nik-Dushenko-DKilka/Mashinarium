import SwiftUI

struct SaveButton: View {
    let repo: Repo
    @EnvironmentObject private var saved: SavedStore

    var body: some View {
        let isSaved = saved.contains(repo)
        IconButton(
            icon: isSaved ? "bookmark.fill" : "bookmark",
            title: isSaved ? "saved.remove" : "saved.add",
            isActive: isSaved
        ) { saved.toggle(repo) }
        .pointer(.hand)
    }
}
