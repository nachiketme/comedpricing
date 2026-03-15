import Foundation

final class TeslaAPIService {
    static let shared = TeslaAPIService()

    // MARK: - Public

    func fetchVehicles() async throws -> [TeslaVehicle] {
        let data = try await request("/api/1/vehicles")
        do {
            return try JSONDecoder().decode(TeslaListResponse<TeslaVehicle>.self, from: data).response ?? []
        } catch {
            let raw = String(data: data, encoding: .utf8) ?? "unreadable"
            throw NSError(domain: "TeslaAPI", code: 0,
                          userInfo: [NSLocalizedDescriptionKey: String(raw.prefix(300))])
        }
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
        let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0

        if statusCode == 401 {
            try await TeslaAuthService.shared.refreshAccessToken()
            guard let newToken = TeslaAuthService.shared.accessToken else {
                throw TeslaError.notAuthenticated
            }
            req.setValue("Bearer \(newToken)", forHTTPHeaderField: "Authorization")
            let (retryData, retryResponse) = try await URLSession.shared.data(for: req)
            let retryStatus = (retryResponse as? HTTPURLResponse)?.statusCode ?? 0
            try throwIfError(data: retryData, statusCode: retryStatus)
            return retryData
        }

        try throwIfError(data: data, statusCode: statusCode)
        return data
    }

    private func throwIfError(data: Data, statusCode: Int) throws {
        guard statusCode < 200 || statusCode >= 300 else { return }
        // Try to extract Tesla's error message
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            let message = (json["error"] as? String)
                ?? (json["message"] as? String)
                ?? (json["error_description"] as? String)
                ?? HTTPURLResponse.localizedString(forStatusCode: statusCode)
            throw NSError(domain: "TeslaAPI", code: statusCode,
                          userInfo: [NSLocalizedDescriptionKey: "Tesla API error (\(statusCode)): \(message)"])
        }
        throw NSError(domain: "TeslaAPI", code: statusCode,
                      userInfo: [NSLocalizedDescriptionKey: "Tesla API error: HTTP \(statusCode)"])
    }
}

private struct TeslaListResponse<T: Codable>: Codable {
    let response: [T]?
}
