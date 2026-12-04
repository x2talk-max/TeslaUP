import SwiftUI

/// Colors from the TeslaUP site (styles.css).
enum Theme {
    static let background = Color(hex: 0x090A0B)
    static let surface = Color(hex: 0x141618)
    static let line = Color(hex: 0x2E3236)
    static let foreground = Color(hex: 0xECEAE6)
    static let muted = Color(hex: 0xA39E96)
    static let steel = Color(hex: 0xC8C9CC)
    static let brand = Color(hex: 0xFF2438)
    static let buy = Color(hex: 0x3DD68C)
    static let hold = Color(hex: 0xFF5A4E)

    static func color(for signal: DealSignal) -> Color { signal == .buy ? buy : hold }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

enum Money {
    static func format(_ value: Double) -> String {
        value.formatted(.currency(code: "USD").precision(.fractionLength(value.rounded() == value ? 0 : 2)))
    }
}
