import CryptoKit
import Foundation

/// One step of the check: what Claude Code should look at, in words the person can change.
struct ScanStep: Codable, Equatable, Identifiable {
    var id = UUID()
    var title: String
    var instructions: String
    var isOn = true

    var isUsable: Bool { isOn && !instructions.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    static var defaults: [ScanStep] {
        [
            ScanStep(title: String(localized: "scan.purposeTitle"), instructions: String(localized: "scan.purposeText")),
            ScanStep(title: String(localized: "scan.fullTitle"), instructions: String(localized: "scan.fullText")),
            ScanStep(title: String(localized: "scan.harmTitle"), instructions: String(localized: "scan.harmText")),
            ScanStep(title: String(localized: "scan.dataTitle"), instructions: String(localized: "scan.dataText")),
            ScanStep(title: String(localized: "scan.hiddenTitle"), instructions: String(localized: "scan.hiddenText")),
            ScanStep(title: String(localized: "scan.reviewTitle"), instructions: String(localized: "scan.reviewText")),
        ]
    }
}

enum ScanModel: String, Codable, CaseIterable {
    case haiku, sonnet, opus
}

/// How projects are checked; every change is stored at once.
@MainActor
final class ScanSettings: ObservableObject {
    private struct Stored: Codable {
        var steps: [ScanStep]
        var model: ScanModel
    }

    @Published var steps: [ScanStep] { didSet { save() } }
    @Published var model: ScanModel { didSet { save() } }

    private let url = URL.applicationSupportDirectory.appending(path: "Mashinarium/scan-settings.json")

    init() {
        let stored = (try? Data(contentsOf: url)).flatMap { try? JSONDecoder().decode(Stored.self, from: $0) }
        steps = stored?.steps ?? ScanStep.defaults
        model = stored?.model ?? .sonnet
    }

    var usableSteps: [ScanStep] { steps.filter(\.isUsable) }

    /// Changes together with everything that can change the answer.
    var fingerprint: String {
        let parts = [model.rawValue, CodeScanner.rules(language: "")] + usableSteps.flatMap { [$0.title, $0.instructions] }
        return SHA256.hash(data: Data(parts.joined(separator: "\0").utf8)).map { String(format: "%02x", $0) }.joined()
    }

    func addStep() { steps.append(ScanStep(title: String(localized: "scan.newStep"), instructions: "")) }
    func remove(_ step: ScanStep) { steps.removeAll { $0.id == step.id } }

    /// Moves a step one place up or down.
    func move(_ step: ScanStep, by offset: Int) {
        guard let index = steps.firstIndex(where: { $0.id == step.id }), steps.indices.contains(index + offset) else { return }
        steps.swapAt(index, index + offset)
    }

    func reset() {
        steps = ScanStep.defaults
        model = .sonnet
    }

    private func save() {
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(Stored(steps: steps, model: model)).write(to: url, options: .atomic)
        } catch {
            NSLog("Saving the check settings failed: %@", error.localizedDescription)
        }
    }
}
