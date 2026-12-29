import SwiftUI

/// The steps of a check and the model that does them.
struct ScanSettingsEditor: View {
    @ObservedObject var settings: ScanSettings

    var body: some View {
        ProjectSection(title: "settings.model") {
            Picker("settings.model", selection: $settings.model) {
                Text("settings.haiku").tag(ScanModel.haiku)
                Text("settings.sonnet").tag(ScanModel.sonnet)
                Text("settings.opus").tag(ScanModel.opus)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
        }
        ProjectSection(title: "settings.steps") {
            VStack(alignment: .leading, spacing: 12) {
                Text("settings.stepsHint").foregroundStyle(Theme.light).lineSpacing(3)
                ForEach($settings.steps) { $step in
                    ScanStepEditor(
                        step: $step, isFirst: step.id == settings.steps.first?.id, isLast: step.id == settings.steps.last?.id,
                        onMove: { settings.move(step, by: $0) }, onDelete: { settings.remove(step) })
                }
                HStack(spacing: 10) {
                    ActionButton(title: "settings.addStep", icon: "plus", action: settings.addStep)
                    ActionButton(title: "settings.reset", action: settings.reset)
                }
            }
        }
    }
}

private struct ScanStepEditor: View {
    @Binding var step: ScanStep
    let isFirst: Bool
    let isLast: Bool
    let onMove: (Int) -> Void
    let onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 4) {
                Toggle("settings.stepIsOn", isOn: $step.isOn)
                    .toggleStyle(.checkbox)
                    .labelsHidden()
                    .accessibilityLabel(Text("settings.stepIsOn"))
                TextField("settings.stepName", text: $step.title)
                    .textFieldStyle(.plain)
                    .font(.system(size: 14, weight: .semibold))
                    .padding(.leading, 6)
                IconButton(icon: "chevron.up", title: "settings.moveUp") { onMove(-1) }.disabled(isFirst).opacity(isFirst ? 0.3 : 1)
                IconButton(icon: "chevron.down", title: "settings.moveDown") { onMove(1) }.disabled(isLast).opacity(isLast ? 0.3 : 1)
                IconButton(icon: "trash", title: "settings.deleteStep", action: onDelete)
            }
            instructions.opacity(step.isOn ? 1 : 0.45)
        }
        .padding(12)
        .background(Theme.dark.opacity(0.35), in: RoundedRectangle(cornerRadius: 10))
    }

    /// The invisible copy of the text makes the editor exactly as tall as its content.
    private var instructions: some View {
        Text(step.instructions + " ")
            .lineSpacing(3)
            .padding(.horizontal, 5)
            .frame(maxWidth: .infinity, minHeight: 40, alignment: .topLeading)
            .hidden()
            .overlay {
                TextEditor(text: $step.instructions)
                    .lineSpacing(3)
                    .scrollContentBackground(.hidden)
                    .scrollDisabled(true)
                    .accessibilityLabel(Text("settings.stepText"))
            }
            .foregroundStyle(Theme.text.opacity(0.85))
    }
}
