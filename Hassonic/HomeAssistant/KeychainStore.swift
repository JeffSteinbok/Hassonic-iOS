import Foundation
import Security

enum KeychainStore {
    private static let service = "\(Bundle.main.bundleIdentifier ?? "Hassonic").homeassistant"

    private static func save(_ value: String, account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)

        var attributes = query
        attributes[kSecValueData as String] = Data(value.utf8)
        SecItemAdd(attributes as CFDictionary, nil)
    }

    private static func load(account: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func saveToken(_ token: String) {
        save(token, account: "accessToken")
    }

    static func loadToken() -> String? {
        load(account: "accessToken")
    }

    static func saveURL(_ url: String) {
        save(url, account: "baseURL")
    }

    static func loadURL() -> String? {
        load(account: "baseURL")
    }

    static func savePushRelayURL(_ url: String) {
        save(url, account: "pushRelayURL")
    }

    static func loadPushRelayURL() -> String? {
        load(account: "pushRelayURL")
    }

    static func saveRefreshToken(_ token: String) {
        save(token, account: "refreshToken")
    }

    static func loadRefreshToken() -> String? {
        load(account: "refreshToken")
    }

    /// Home-network URL, preferred over `baseURL` (external) whenever it's
    /// actually reachable. See ConnectionURLResolver.
    static func saveInternalURL(_ url: String) {
        save(url, account: "internalURL")
    }

    static func loadInternalURL() -> String? {
        load(account: "internalURL")
    }

    /// The dashboard file in the server's www folder, saved only when it isn't
    /// the build's default. See ServerSettings.
    static func saveDashboardFile(_ name: String?) {
        if let name { save(name, account: "dashboardFile") } else { delete(account: "dashboardFile") }
    }

    static func loadDashboardFile() -> String? {
        load(account: "dashboardFile")
    }

    /// The sign-in client ID the saved tokens were issued to, saved only when
    /// it isn't the build's default. See ServerSettings.
    static func saveOAuthClientID(_ clientID: String?) {
        if let clientID { save(clientID, account: "oauthClientID") } else { delete(account: "oauthClientID") }
    }

    static func loadOAuthClientID() -> String? {
        load(account: "oauthClientID")
    }

    private static func delete(account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }

    /// Removes everything stored here: both tokens, the external and internal
    /// URLs, the push relay URL, the dashboard file and the sign-in client ID.
    /// Called on sign-out. `trustedSSID` is what older builds saved for the
    /// Wi-Fi check, removed so it doesn't linger.
    static func deleteAll() {
        let accounts = [
            "accessToken", "refreshToken", "baseURL", "pushRelayURL", "internalURL",
            "dashboardFile", "oauthClientID", "trustedSSID",
        ]
        accounts.forEach(delete(account:))
    }
}
