import Foundation
import SwiftUI

extension Decimal {
    var currencyString: String {
        formatted(.currency(code: Locale.current.currency?.identifier ?? "USD"))
    }

    var doubleValue: Double {
        (self as NSDecimalNumber).doubleValue
    }
}

extension Color {
    /// Creates a color from a "#RRGGBB" hex string. Falls back to accent-ish blue.
    init(hex: String) {
        var value: UInt64 = 0x5E81AC
        let trimmed = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        if trimmed.count == 6, let parsed = UInt64(trimmed, radix: 16) {
            value = parsed
        }
        self.init(
            .sRGB,
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }
}
