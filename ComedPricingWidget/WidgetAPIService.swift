import Foundation

struct WidgetPricePoint {
    let timestamp: Date
    let price: Double
}

struct WidgetData {
    let current: WidgetPricePoint
    let recent: [WidgetPricePoint]  // last 3 x 5-min readings
    let fetchedAt: Date

    var trend: Trend {
        guard recent.count >= 2 else { return .stable }
        let first = recent.last!.price
        let last = recent.first!.price
        let diff = last - first
        if diff > 0.5 { return .rising }
        if diff < -0.5 { return .falling }
        return .stable
    }

    enum Trend {
        case rising, falling, stable

        var symbol: String {
            switch self {
            case .rising:  return "arrow.up"
            case .falling: return "arrow.down"
            case .stable:  return "minus"
            }
        }

        var label: String {
            switch self {
            case .rising:  return "Rising"
            case .falling: return "Falling"
            case .stable:  return "Stable"
            }
        }
    }
}

enum WidgetAPIService {
    static func fetch() async throws -> WidgetData {
        async let currentEntries: [RawEntry] = fetchRaw(type: "currenthouraverage")
        async let feedEntries: [RawEntry] = fetchRaw(type: "5minutefeed")

        let (current, feed) = try await (currentEntries, feedEntries)

        guard let currentEntry = current.first,
              let currentPoint = makePoint(currentEntry) else {
            throw URLError(.cannotParseResponse)
        }

        let recentPoints = feed.prefix(3).compactMap { makePoint($0) }

        return WidgetData(
            current: currentPoint,
            recent: Array(recentPoints),
            fetchedAt: Date()
        )
    }

    // MARK: - Private

    private struct RawEntry: Codable {
        let millisUTC: String
        let price: String
    }

    private static func fetchRaw(type queryType: String) async throws -> [RawEntry] {
        var components = URLComponents(string: "https://hourlypricing.comed.com/api")!
        components.queryItems = [URLQueryItem(name: "type", value: queryType)]
        guard let url = components.url else { throw URLError(.badURL) }
        let (data, _) = try await URLSession.shared.data(from: url)
        return try JSONDecoder().decode([RawEntry].self, from: data)
    }

    private static func makePoint(_ entry: RawEntry) -> WidgetPricePoint? {
        guard let millis = Double(entry.millisUTC), let price = Double(entry.price) else { return nil }
        return WidgetPricePoint(
            timestamp: Date(timeIntervalSince1970: millis / 1000),
            price: price
        )
    }
}
