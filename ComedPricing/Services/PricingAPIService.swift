import Foundation

actor PricingAPIService {
    static let shared = PricingAPIService()

    private let baseURL = "https://hourlypricing.comed.com/api"

    // MARK: - Public API

    func fetchCurrentHourAverage() async throws -> PricePoint {
        let entries: [RawPriceEntry] = try await fetch(type: "currenthouraverage")
        guard let first = entries.first, let point = PricePoint.from(first) else {
            throw APIError.emptyResponse
        }
        return point
    }

    func fetchFiveMinuteFeed() async throws -> [PricePoint] {
        let entries: [RawPriceEntry] = try await fetch(type: "5minutefeed")
        return entries.compactMap { PricePoint.from($0) }
    }

    func fetchDayPrices() async throws -> [PricePoint] {
        let entries: [RawPriceEntry] = try await fetch(type: "5minutefeed")
        let points = entries.compactMap { PricePoint.from($0) }

        // Group into hourly averages
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: points) { point in
            calendar.dateInterval(of: .hour, for: point.timestamp)?.start ?? point.timestamp
        }
        return grouped.map { (hourStart, pts) in
            let avg = pts.map(\.price).reduce(0, +) / Double(pts.count)
            return PricePoint(id: UUID(), timestamp: hourStart, price: avg)
        }
        .sorted { $0.timestamp < $1.timestamp }
    }

    // MARK: - Private

    private func fetch<T: Decodable>(type queryType: String) async throws -> [T] {
        var components = URLComponents(string: baseURL)!
        components.queryItems = [URLQueryItem(name: "type", value: queryType)]
        guard let url = components.url else { throw APIError.invalidURL }

        let (data, response) = try await URLSession.shared.data(from: url)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw APIError.badResponse
        }
        return try JSONDecoder().decode([T].self, from: data)
    }
}

enum APIError: LocalizedError {
    case invalidURL
    case badResponse
    case emptyResponse

    var errorDescription: String? {
        switch self {
        case .invalidURL:    return "Invalid API URL."
        case .badResponse:   return "Received an unexpected response from the server."
        case .emptyResponse: return "No price data available."
        }
    }
}
