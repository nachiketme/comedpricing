import Foundation

enum TeslaConfig {
    static let clientID = "YOUR_CLIENT_ID_HERE"
    static let redirectURI = "chargemyev://auth/callback"
    static let baseURL = "https://fleet-api.prd.na.vn.cloud.tesla.com"
    static let authURL = "https://auth.tesla.com/oauth2/v3/authorize"
    static let tokenURL = "https://auth.tesla.com/oauth2/v3/token"
    static let scopes = "openid vehicle_device_data vehicle_cmds vehicle_charging_cmds offline_access"
}
