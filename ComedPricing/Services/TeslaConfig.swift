import Foundation

enum TeslaConfig {
    static let clientID: String = Bundle.main.infoDictionary?["TeslaClientID"] as? String ?? ""
    static let redirectURI = "chargemyev://auth/callback"
    static let baseURL = "https://fleet-api.prd.na.vn.cloud.tesla.com"
    static let authURL = "https://auth.tesla.com/oauth2/v3/authorize"
    static let tokenURL = "https://auth.tesla.com/oauth2/v3/token"
    // Space-separated scopes — must match what's approved in Tesla Developer Portal
    static let scopes = "openid vehicle_device_data vehicle_cmds vehicle_charging_cmds offline_access"
    // Domain where your public key is hosted (used during partner registration)
    static let domain = "yourdomain.github.io"
}
