import SwiftUI

/// The README retold as short sections.
struct ProjectAbout: View {
    let readme: ReadmeDigest?
    let hasDescription: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            if let summary = readme?.summary {
                ProjectSection(title: "project.about") { paragraph(summary) }
            } else if readme != nil, !hasDescription {
                ProjectSection(title: "project.about") {
                    Text("project.noDescription").foregroundStyle(Theme.light)
                }
            }
            if let highlights = readme?.highlights, !highlights.isEmpty {
                ProjectSection(title: "project.highlights") {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(highlights, id: \.self, content: highlight)
                    }
                }
            }
            if let requirements = readme?.requirements {
                ProjectSection(title: "project.requirements") { paragraph(requirements) }
            }
            if let images = readme?.images, !images.isEmpty {
                ProjectSection(title: "project.screenshots") {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(images, id: \.self) { ProjectScreenshot(url: $0) }
                    }
                }
            }
        }
        .font(.system(size: 14))
    }

    private func paragraph(_ text: String) -> some View {
        Text(text)
            .lineSpacing(4)
            .foregroundStyle(Theme.text.opacity(0.85))
            .textSelection(.enabled)
    }

    private func highlight(_ item: ReadmeDigest.Highlight) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            if let title = item.title {
                Text(title).fontWeight(.semibold).foregroundStyle(Theme.text)
            }
            if !item.text.isEmpty { paragraph(item.text) }
        }
    }
}
