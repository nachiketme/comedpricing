import SwiftUI

extension Color {
    static func forPriceStatus(_ status: PriceStatus) -> Color {
        switch status {
        case .negative: return .purple
        case .low:      return .green
        case .normal:   return .accentColor
        case .high:     return .red
        }
    }
}
