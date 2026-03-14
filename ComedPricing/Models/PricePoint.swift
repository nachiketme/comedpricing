import Foundation

enum PriceStatus {
    case negative
    case low
    case normal
    case high

    static func from(price: Double, threshold: Double) -> PriceStatus {
        if price < 0 { return .negative }
        if price <= threshold { return .low }
        if price <= 10.0 { return .normal }
        return .high
    }

    var label: String {
        switch self {
        case .negative: return "Negative"
        case .low:      return "Low"
        case .normal:   return "Normal"
        case .high:     return "High"
        }
    }
}

struct PricePoint: Identifiable, Equatable {
    let id: UUID
    let timestamp: Date
    let price: Double  // cents per kWh

    var isNegative: Bool { price < 0 }

    // MARK: - Factory from raw API types

    static func from(_ entry: RawPriceEntry) -> PricePoint? {
        guard
            let millis = Double(entry.millisUTC),
            let price = Double(entry.price)
        else { return nil }
        let date = Date(timeIntervalSince1970: millis / 1000)
        return PricePoint(id: UUID(), timestamp: date, price: price)
    }

}
