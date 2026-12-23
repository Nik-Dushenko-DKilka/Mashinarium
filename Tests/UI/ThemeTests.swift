import AppKit
import SwiftUI
import Testing
@testable import Mashinarium

struct ThemeTests {
    private func hex(_ color: Color) -> String {
        let c = NSColor(color).usingColorSpace(.sRGB)!
        return [c.redComponent, c.greenComponent, c.blueComponent, c.alphaComponent]
            .map { String(format: "%02X", Int(($0 * 255).rounded())) }.joined()
    }

    @Test func hexNumbersBecomeColors() {
        #expect(hex(Color(hex: 0x123456)) == "123456FF")
        #expect(hex(Color(hex: 0x000000)) == "000000FF" && hex(Color(hex: 0xFFFFFF)) == "FFFFFFFF")
    }

    @Test func theAgreedPaletteStays() {
        #expect(
            [Theme.background, Theme.dark, Theme.medium, Theme.light, Theme.text, Theme.red, Theme.green, Theme.divider].map(hex)
                == ["1A1B1CFF", "404243FF", "565859FF", "929699FF", "E6E7E8FF", "D0726CFF", "7FB58AFF", "404243FF"])
    }

    @Test func rowsStandOutWhenSelectedOrHovered() {
        #expect(hex(Theme.rowFill(selected: true, hovered: false)) == "404243B3")
        #expect(hex(Theme.rowFill(selected: true, hovered: true)) == "404243B3")
        #expect(hex(Theme.rowFill(selected: false, hovered: true)) == "40424359")
        #expect(hex(Theme.rowFill(selected: false, hovered: false)).hasSuffix("00"))
    }

    /// Secondary text must stay readable on the background (WCAG asks for 4.5).
    @Test func textHasEnoughContrast() {
        func luminance(_ color: Color) -> Double {
            let c = NSColor(color).usingColorSpace(.sRGB)!
            func linear(_ part: CGFloat) -> Double {
                let value = Double(part)
                return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
            }
            let parts = [linear(c.redComponent), linear(c.greenComponent), linear(c.blueComponent)]
            return 0.2126 * parts[0] + 0.7152 * parts[1] + 0.0722 * parts[2]
        }
        for color in [Theme.text, Theme.light, Theme.red, Theme.green] {
            #expect((luminance(color) + 0.05) / (luminance(Theme.background) + 0.05) >= 4.5)
        }
    }
}
