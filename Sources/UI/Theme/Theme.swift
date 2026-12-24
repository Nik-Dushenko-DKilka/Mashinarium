import SwiftUI

/// Near-black background plus three grays sampled from the paint swatches.
enum Theme {
    static let background = Color(hex: 0x1A1B1C)
    /// 30BB 05/022, #404243
    static let dark = Color(hex: 0x404243)
    /// 30BB 10/019, #565859
    static let medium = Color(hex: 0x565859)
    /// 30BB 16/031, #929699
    static let light = Color(hex: 0x929699)

    static let text = Color(hex: 0xE6E7E8)

    /// Accents, muted to sit with the grays.
    static let red = Color(hex: 0xD0726C)
    static let amber = Color(hex: 0xD0A96C)
    static let green = Color(hex: 0x7FB58A)

    static let divider = dark
    static let sidebarWidth: CGFloat = 260
    /// Space kept clear for the window buttons.
    static let titleBarHeight: CGFloat = 44

    static func rowFill(selected: Bool, hovered: Bool) -> Color {
        selected ? dark.opacity(0.7) : hovered ? dark.opacity(0.35) : .clear
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double(hex >> 16 & 0xFF) / 255,
            green: Double(hex >> 8 & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255)
    }
}
