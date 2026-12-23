import SwiftUI

enum ChessTheme {
    static let background = Color(hex: 0x171A1D)
    static let panel = Color(hex: 0x262B30)
    static let raised = Color(hex: 0x30363D)
    static let green = Color(hex: 0x81B64C)
    static let text = Color(hex: 0xF1F3F5)
    static let muted = Color(hex: 0x9AA3AA)
    static let lightSquare = Color(hex: 0xEEEED2)
    static let darkSquare = Color(hex: 0x769656)
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 255) / 255,
                  green: Double((hex >> 8) & 255) / 255,
                  blue: Double(hex & 255) / 255,
                  opacity: 1)
    }
}
