import SwiftUI

/// Starts the project's app; a ring shows the progress while it is being installed.
struct RunButton: View {
    static let size: CGFloat = 29

    let repo: Repo
    @EnvironmentObject private var apps: AppsStore
    @State private var isHovered = false
    private let shape = RoundedRectangle(cornerRadius: 7)

    var body: some View {
        let work = apps.work[repo.id]
        let title: LocalizedStringKey = work != nil ? "app.stop" : apps.app(of: repo) != nil ? "project.run" : "app.installAndRun"
        Button {
            if work == nil { apps.run(repo) } else { apps.stop(repo) }
        } label: {
            Group {
                if let work {
                    WorkRing(work: work)
                } else {
                    Image(systemName: "play.fill").font(.system(size: 11))
                }
            }
            .foregroundStyle(Theme.green)
            .frame(width: Self.size, height: Self.size)
            .background(isHovered ? Theme.green.opacity(0.2) : Theme.dark.opacity(0.5), in: shape)
            .overlay { shape.strokeBorder(isHovered ? Theme.green.opacity(0.5) : Theme.medium.opacity(0.6), lineWidth: 1) }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .pointer(.hand)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.2)) { isHovered = hovering }
        }
        .help(Text(title))
        .accessibilityLabel(Text(title))
    }
}

/// A ring that fills up; a small square inside says that a click stops the work.
struct WorkRing: View {
    let work: AppsStore.Work

    var body: some View {
        ZStack {
            Circle().stroke(Theme.medium, lineWidth: 2)
            Circle().trim(from: 0, to: part).stroke(Theme.green, style: .init(lineWidth: 2, lineCap: .round))
                .rotationEffect(.degrees(-90))
            RoundedRectangle(cornerRadius: 1).frame(width: 5, height: 5)
        }
        .frame(width: 15, height: 15)
    }

    private var part: Double {
        switch work {
        case .looking: 0.05
        case .downloading(let part): max(0.05, part)
        case .unpacking: 1
        }
    }
}
