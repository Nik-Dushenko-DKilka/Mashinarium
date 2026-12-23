import SwiftUI

enum Theme {
    static let background = Color(hex: 0x1A1B1C)
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double(hex >> 16 & 0xFF) / 255,
                  green: Double(hex >> 8 & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}
