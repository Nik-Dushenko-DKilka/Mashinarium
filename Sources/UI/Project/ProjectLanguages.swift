import SwiftUI

struct ProjectLanguages: View {
    let languages: [LanguageShare]

    var body: some View {
        ProjectSection(title: "project.languages") {
            VStack(spacing: 10) {
                ForEach(languages, content: row)
            }
        }
    }

    private func row(_ language: LanguageShare) -> some View {
        VStack(spacing: 5) {
            HStack {
                Text(language.name).foregroundStyle(Theme.text)
                Spacer()
                Text(language.share.formatted(.percent.precision(.fractionLength(0...1))))
                    .monospacedDigit()
                    .foregroundStyle(Theme.light)
            }
            .font(.system(size: 13))
            GeometryReader { geometry in
                Capsule().fill(Theme.dark)
                    .overlay(alignment: .leading) {
                        Capsule().fill(Theme.light).frame(width: max(4, geometry.size.width * language.share))
                    }
            }
            .frame(height: 4)
        }
        .accessibilityElement(children: .combine)
    }
}
