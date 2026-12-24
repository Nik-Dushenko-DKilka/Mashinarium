import SwiftUI
import Testing
@testable import Mashinarium

@MainActor
struct FlowLayoutTests {
    private func height(width: CGFloat, items: [CGFloat]) -> CGFloat {
        let flow = FlowLayout(spacing: 10, rowSpacing: 5) {
            ForEach(items.indices, id: \.self) { Color.clear.frame(width: items[$0], height: 20) }
        }
        return NSHostingController(rootView: flow).sizeThatFits(in: CGSize(width: width, height: 1000)).height
    }

    @Test func startsARowOnlyWhenTheSpaceRunsOut() {
        #expect(height(width: 110, items: [50, 50]) == 20, "they fit exactly")
        #expect(height(width: 109, items: [50, 50]) == 45)
        #expect(height(width: 110, items: [50, 50, 50, 50, 50]) == 70)
        #expect(height(width: 40, items: [50]) == 20, "a wide first item needs no empty row above")
        #expect(height(width: 100, items: []) == 0)
    }
}
