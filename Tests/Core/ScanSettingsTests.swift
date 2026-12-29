import Foundation
import Testing
@testable import Mashinarium

@MainActor
struct ScanSettingsTests {
    init() { Sandbox.reset() }

    @Test func startsWithFourWrittenSteps() {
        let settings = ScanSettings()
        #expect(settings.steps.count == 4 && settings.usableSteps.count == 4 && settings.model == .sonnet)
        #expect(settings.steps.allSatisfy { $0.instructions.count > 100 }, "the texts are translated")
    }

    @Test func changesSurviveRelaunch() {
        let settings = ScanSettings()
        settings.steps[0].instructions = "Look at the icons"
        settings.steps[1].isOn = false
        settings.model = .opus
        let again = ScanSettings()
        #expect(again.steps == settings.steps && again.model == .opus)
        again.reset()
        #expect(ScanSettings().steps.map(\.instructions) == ScanStep.defaults.map(\.instructions) && ScanSettings().model == .sonnet)
    }

    @Test func stepsCanBeAddedMovedAndDeleted() {
        let settings = ScanSettings(), first = settings.steps[0], last = settings.steps[3]
        settings.move(first, by: 1)
        #expect(settings.steps[1] == first)
        settings.move(last, by: 1)  // nowhere to go
        #expect(settings.steps[3] == last)
        settings.remove(first)
        #expect(settings.steps.count == 3 && !settings.steps.contains(first))
        settings.addStep()
        #expect(settings.steps.count == 4 && settings.usableSteps.count == 3, "a step without instructions is skipped")
    }
}
