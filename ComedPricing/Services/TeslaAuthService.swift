import Foundation
import AuthenticationServices
import Security

struct TeslaVehicle: Codable, Identifiable {
    let id: Int64
    let display_name: String
    let state: String
}

struct TeslaTokenResponse: Codable {
    let access_token: String
    let refresh_token: String?
}

enum TeslaError: LocalizedError {
    case notAuthenticated
    case authFailed
    case noVehicleSelected

    var errorDescription: String? {
        switch self {
        case .notAuthenticated:   return "Not connected to Tesla. Please connect in Settings."
        case .authFailed:         return "Tesla authentication failed."
        case .noVehicleSelected:  return "No vehicle selected. Please choose one in Settings."
        }
    }
}

final class TeslaAuthService: ObservableObject {
    static let shared = TeslaAuthService()

    @Published var isConnected = false
    @Published var isAuthenticating = false
    @Published var vehicles: [TeslaVehicle] = []
    @Published var selectedVehicleID: Int64?

    private var authSession: ASWebAuthenticationSession?
    private let presentationProvider = TeslaAuthPresentationProvider()

    private init() {
        isConnected = loadToken("tesla_access") != nil
        if let raw = UserDefaults.standard.string(forKey: "teslaVehicleID"),
           let id = Int64(raw) {
            selectedVehicleID = id
        }
    }

    var accessToken: String? { loadToken("tesla_access") }

    // MARK: - Auth

    @MainActor
    func authenticate() async throws {
        isAuthenticating = true
        defer { isAuthenticating = false }

        var comps = URLComponents(string: TeslaConfig.authURL)!
        comps.queryItems = [
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "client_id",     value: TeslaConfig.clientID),
            URLQueryItem(name: "redirect_uri",  value: TeslaConfig.redirectURI),
            URLQueryItem(name: "scope",         value: TeslaConfig.scopes),
            URLQueryItem(name: "state",         value: UUID().uuidString)
        ]

        let callbackURL: URL = try await withCheckedThrowingContinuation { continuation in
            let session = ASWebAuthenticationSession(
                url: comps.url!,
                callbackURLScheme: "chargemyev"
            ) { [weak self] url, error in
                self?.authSession = nil
                if let error = error {
                    continuation.resume(throwing: error)
                } else if let url = url {
                    continuation.resume(returning: url)
                } else {
                    continuation.resume(throwing: TeslaError.authFailed)
                }
            }
            session.presentationContextProvider = presentationProvider
            session.prefersEphemeralWebBrowserSession = false
            session.start()
            authSession = session
        }

        guard let code = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false)?
            .queryItems?.first(where: { $0.name == "code" })?.value
        else { throw TeslaError.authFailed }

        try await exchangeCode(code)
        isConnected = true

        let fetched = try await TeslaAPIService.shared.fetchVehicles()
        vehicles = fetched
        if fetched.count == 1 {
            selectVehicle(fetched[0])
        }
    }

    func disconnect() {
        deleteToken("tesla_access")
        deleteToken("tesla_refresh")
        vehicles = []
        selectedVehicleID = nil
        UserDefaults.standard.removeObject(forKey: "teslaVehicleID")
        isConnected = false
    }

    func selectVehicle(_ vehicle: TeslaVehicle) {
        selectedVehicleID = vehicle.id
        UserDefaults.standard.set(String(vehicle.id), forKey: "teslaVehicleID")
    }

    func refreshAccessToken() async throws {
        guard let refresh = loadToken("tesla_refresh") else { throw TeslaError.notAuthenticated }
        var req = URLRequest(url: URL(string: TeslaConfig.tokenURL)!)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONSerialization.data(withJSONObject: [
            "grant_type":    "refresh_token",
            "client_id":     TeslaConfig.clientID,
            "refresh_token": refresh
        ])
        let (data, _) = try await URLSession.shared.data(for: req)
        let tokens = try JSONDecoder().decode(TeslaTokenResponse.self, from: data)
        saveToken(tokens.access_token, key: "tesla_access")
        if let r = tokens.refresh_token { saveToken(r, key: "tesla_refresh") }
    }

    // MARK: - Private

    private func exchangeCode(_ code: String) async throws {
        var req = URLRequest(url: URL(string: TeslaConfig.tokenURL)!)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONSerialization.data(withJSONObject: [
            "grant_type":   "authorization_code",
            "client_id":    TeslaConfig.clientID,
            "code":         code,
            "redirect_uri": TeslaConfig.redirectURI
        ])
        let (data, _) = try await URLSession.shared.data(for: req)
        let tokens = try JSONDecoder().decode(TeslaTokenResponse.self, from: data)
        saveToken(tokens.access_token, key: "tesla_access")
        if let r = tokens.refresh_token { saveToken(r, key: "tesla_refresh") }
    }

    // MARK: - Keychain

    private func saveToken(_ value: String, key: String) {
        let data = Data(value.utf8)
        let query: [String: Any] = [
            kSecClass as String:       kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecValueData as String:   data
        ]
        SecItemDelete(query as CFDictionary)
        SecItemAdd(query as CFDictionary, nil)
    }

    private func loadToken(_ key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String:       kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String:  true,
            kSecMatchLimit as String:  kSecMatchLimitOne
        ]
        var result: AnyObject?
        SecItemCopyMatching(query as CFDictionary, &result)
        guard let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private func deleteToken(_ key: String) {
        let query: [String: Any] = [
            kSecClass as String:       kSecClassGenericPassword,
            kSecAttrAccount as String: key
        ]
        SecItemDelete(query as CFDictionary)
    }
}

// MARK: - Presentation Provider

private class TeslaAuthPresentationProvider: NSObject, ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow } ?? ASPresentationAnchor()
    }
}
