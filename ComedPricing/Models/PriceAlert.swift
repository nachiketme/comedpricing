import Foundation

struct PriceAlert: Codable, Equatable {
    var isEnabled: Bool = true
    var thresholdCents: Double = 3.0
}
