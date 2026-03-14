import Foundation

final class TeslaAPIService {
    static let shared = TeslaAPIService()

    // MARK: - Public

    func fetchVehicles() async throws -> [TeslaVehicle] {
        let data = try await request("/api/1/vehicles")
        return try JSONDecoder().decode(TeslaListResponse<TeslaVehicle>.self, from: data).response
    }

    func startCharging() async throws {
        guard let id = TeslaAuthService.shared.selectedVehicleID else {
            throw TeslaError.noVehicleSelected
        }
        try await wakeVehicle(id)
        _ = try await request("/api/1/vehicles/\(id)/command/charge_start", method: "POST")
    }

    func stopCharging() async throws {
        guard let id = TeslaAuthService.shared.selectedVehicleID else {
            throw TeslaError.noVehicleSelected
        }
        _ = try await request("/api/1/vehicles/\(id)/command/charge_stop", method: "POST")
    }

    // MARK: - Private

    private func wakeVehicle(_ id: Int64) async throws {
        _ = try await request("/api/1/vehicles/\(id)/wake_up", method: "POST")
        // Allow vehicle time to wake before sending commands
        try await Task.sleep(nanoseconds: 5_000_000_000)
    }

    private func request(_ path: String, method: String = "GET") async throws -> Data {
        guard let token = TeslaAuthService.shared.accessToken else {
            throw TeslaError.notAuthenticated
        }

        var req = URLRequest(url: URL(string: TeslaConfig.baseURL + path)!)
        req.httpMethod = method
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let (data, response) = try await URLSession.shared.data(for: req)

        if (response as? HTTPURLResponse)?.statusCode == 401 {
            try await TeslaAuthService.shared.refreshAccessToken()
            guard let newToken = TeslaAuthService.shared.accessToken else {
                throw TeslaError.notAuthenticated
            }
            req.setValue("Bearer \(newToken)", forHTTPHeaderField: "Authorization")
            let (retryData, _) = try await URLSession.shared.data(for: req)
            return retryData
        }

        return data
    }
}

private struct TeslaListResponse<T: Codable>: Codable {
    let response: [T]
}
